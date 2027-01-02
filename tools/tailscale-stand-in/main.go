// Command standin is a stand-in for Tailscale's service, for testing Openote's Tailscale setup with the real
// Tailscale program and no account: a control server (Tailscale's own test one), a DERP relay, a
// Funnel relay (TLS passthrough by name, as the real one), DNS over HTTPS, and sign-in pages that
// are completed over HTTP. Nothing leaves this machine.
package main

import (
	"bufio"
	"context"
	"crypto/tls"
	"encoding/json"
	"errors"
	"flag"
	"fmt"
	"io"
	"log"
	"net"
	"net/http"
	"net/http/httptest"
	"net/netip"
	"os"
	"strings"
	"time"

	"tailscale.com/derp/derpserver"
	"tailscale.com/net/netns"
	"tailscale.com/tailcfg"
	"tailscale.com/tailcfg/nodecap"
	"tailscale.com/tsnet"
	"tailscale.com/tstest/integration/testcontrol"
	"tailscale.com/types/key"
	"tailscale.com/types/logger"
)

var (
	ip       = flag.String("ip", "172.17.0.1", "")
	approval = flag.Bool("approval", false, "new devices need an administrator")
	dir      = flag.String("dir", "/tmp/standin/state", "")
)

const suffix = "stand-in.ts.net"

func must[T any](v T, err error) T {
	if err != nil {
		log.Fatal(err)
	}
	return v
}

func main() {
	flag.Parse()
	netns.SetEnabled(false)
	d := derpserver.New(key.NewNode(), logger.Discard)
	ts := httptest.NewUnstartedServer(derpserver.Handler(d))
	ts.Listener = must(net.Listen("tcp", *ip+":9101"))
	ts.Config.TLSNextProto = map[string]func(*http.Server, *tls.Conn, http.Handler){}
	ts.StartTLS()
	dm := &tailcfg.DERPMap{Regions: map[tailcfg.DERPRegionID]*tailcfg.DERPRegion{1: {RegionID: 1, RegionCode: "test",
		Nodes: []*tailcfg.DERPNode{{Name: "t1", RegionID: 1, HostName: *ip, IPv4: *ip, IPv6: "none", STUNPort: -1, DERPPort: 9101, InsecureForTests: true}}}}}

	// Funnel and HTTPS start switched off for the person's network.
	off := tailcfg.NodeCapMap{nodecap.FileSharing: {}}
	on := tailcfg.NodeCapMap{nodecap.HTTPS: {}, nodecap.Funnel: {}, nodecap.FileSharing: {}, nodecap.FunnelPorts + "?ports=443,8443,10000": {}}
	c := &testcontrol.Server{DERPMap: dm, DNSConfig: &tailcfg.DNSConfig{Proxied: true}, MagicDNSDomain: suffix,
		RequireAuth: true, RequireMachineAuth: *approval, ExplicitBaseURL: "http://" + *ip + ":9100", Logf: logger.Discard, DefaultNodeCapabilities: &off}
	c.OnFeatureQuery = func(w http.ResponseWriter, r *http.Request) {
		io.Copy(io.Discard, r.Body)
		json.NewEncoder(w).Encode(tailcfg.QueryFeatureResponse{Text: "Funnel is not enabled on your tailnet.\nTo enable, visit:", URL: "https://login.tailscale.com/f/funnel?node=standin", ShouldWait: true})
	}
	cl := must(net.Listen("tcp", *ip+":9100"))
	go http.Serve(cl, c)

	// The relay is a machine of its own in the network, and the only one allowed to bring visitors in.
	os.RemoveAll(*dir)
	relay := join(c, "funnel-ingress")
	rlc := must(relay.LocalClient())
	c.SetUnsignedPeerAPIOnly(must(rlc.StatusWithoutPeers(context.Background())).Self.PublicKey, true)
	// Another device of the same person's, allowed everything the network allows.
	neighbour := join(c, "neighbour")
	relayKey := must(rlc.StatusWithoutPeers(context.Background())).Self.PublicKey

	find := func(host string) *tailcfg.Node {
		for _, n := range c.AllNodes() {
			if strings.TrimSuffix(n.Name, ".") == host {
				return n
			}
		}
		return nil
	}
	// The public side: reads the name from the TLS hello and passes the bytes on, unopened.
	pub := must(net.Listen("tcp", "127.0.0.1:9443"))
	go func() {
		for {
			conn, err := pub.Accept()
			if err != nil {
				return
			}
			go func() {
				defer conn.Close()
				var hello []byte
				host, hello, err := sni(conn)
				if err != nil {
					return
				}
				n := find(host)
				if n == nil {
					return
				}
				out, err := ingress(relay, n, conn.RemoteAddr().String(), host+":443")
				if err != nil {
					log.Printf("relay %s: %v", host, err)
					return
				}
				defer out.Close()
				out.Write(hello)
				go func() { io.Copy(out, conn); out.Close() }()
				io.Copy(conn, out)
			}()
		}
	}()

	// Controls for the test, and DNS over HTTPS.
	http.HandleFunc("/signin", func(w http.ResponseWriter, r *http.Request) { fmt.Fprint(w, c.CompleteAuth(r.FormValue("url"))) })
	http.HandleFunc("/approve", func(w http.ResponseWriter, r *http.Request) {
		for _, n := range c.AllNodes() {
			n.MachineAuthorized = true
			c.UpdateNode(n)
		}
	})
	http.HandleFunc("/funnel", func(w http.ResponseWriter, r *http.Request) {
		for _, n := range c.AllNodes() {
			c.SetNodeCapMap(n.Key, on)
		}
	})
	http.HandleFunc("/expire", func(w http.ResponseWriter, r *http.Request) {
		for _, n := range c.AllNodes() {
			if n.Key != relayKey && !strings.HasPrefix(n.Name, "neighbour") {
				n.KeyExpiry = time.Now().Add(must(time.ParseDuration(r.FormValue("in")))).UTC()
				c.UpdateNode(n)
			}
		}
	})
	http.HandleFunc("/nodes", func(w http.ResponseWriter, r *http.Request) {
		for _, n := range c.AllNodes() {
			fmt.Fprintln(w, n.Name, n.Addresses, n.Hostinfo.WireIngress(), n.Hostinfo.IngressEnabled())
		}
	})
	// A neighbour in the same network tries a port on another device.
	http.HandleFunc("/neighbour", func(w http.ResponseWriter, r *http.Request) {
		n := find(r.FormValue("host"))
		ctx, cancel := context.WithTimeout(r.Context(), 4*time.Second)
		defer cancel()
		to := r.FormValue("ip")
		if to == "" {
			to = n.Addresses[0].Addr().String()
		}
		cn, err := neighbour.Dial(ctx, "tcp", net.JoinHostPort(to, r.FormValue("port")))
		if err != nil {
			fmt.Fprint(w, "closed")
			return
		}
		defer cn.Close()
		cn.SetDeadline(time.Now().Add(2 * time.Second))
		io.WriteString(cn, "GET / HTTP/1.0\r\n\r\n")
		b, err := io.ReadAll(cn)
		_ = err
		fmt.Fprintf(w, "open %q", first(string(b), 60))
	})
	http.HandleFunc("/dns-query", func(w http.ResponseWriter, r *http.Request) {
		a := []map[string]any{}
		if n := find(r.FormValue("name")); n != nil && n.Hostinfo.WireIngress() || n != nil && n.Hostinfo.IngressEnabled() {
			a = append(a, map[string]any{"type": 1, "data": "127.0.0.1"})
		}
		json.NewEncoder(w).Encode(map[string]any{"Status": 0, "Answer": a})
	})
	log.Println("ready")
	log.Fatal(http.ListenAndServe("127.0.0.1:9102", nil))
}

func first(s string, n int) string {
	if len(s) > n {
		return s[:n]
	}
	return s
}

type peek struct {
	net.Conn
	got []byte
}

func (p *peek) Read(b []byte) (int, error) {
	n, err := p.Conn.Read(b)
	p.got = append(p.got, b[:n]...)
	return n, err
}
func (p *peek) Write(b []byte) (int, error) { return 0, errors.New("read only") }

func sni(c net.Conn) (string, []byte, error) {
	p := &peek{Conn: c}
	var host string
	tls.Server(p, &tls.Config{GetConfigForClient: func(h *tls.ClientHelloInfo) (*tls.Config, error) {
		host = h.ServerName
		return nil, errors.New("seen")
	}}).Handshake()
	if host == "" {
		return "", nil, errors.New("no name")
	}
	return host, p.got, nil
}

type buffered struct {
	net.Conn
	r *bufio.Reader
}

func (b *buffered) Read(p []byte) (int, error) { return b.r.Read(p) }

func ingress(from *tsnet.Server, n *tailcfg.Node, src, target string) (net.Conn, error) {
	var port uint16
	svcs := n.Hostinfo.Services()
	for i := range svcs.Len() {
		if s := svcs.At(i); s.Proto == tailcfg.PeerAPI4 {
			port = s.Port
		}
	}
	if port == 0 {
		return nil, errors.New("no peer api")
	}
	to := netip.AddrPortFrom(n.Addresses[0].Addr(), port).String()
	ctx, cancel := context.WithTimeout(context.Background(), 20*time.Second)
	defer cancel()
	out, err := from.Dial(ctx, "tcp", to)
	if err != nil {
		return nil, err
	}
	req, _ := http.NewRequest("POST", "/v0/ingress", nil)
	req.Host = to
	req.Header.Set("Tailscale-Ingress-Src", "203.0.113.7:5555")
	req.Header.Set("Tailscale-Ingress-Target", target)
	if err := req.Write(out); err != nil {
		return nil, err
	}
	br := bufio.NewReader(out)
	res, err := http.ReadResponse(br, req)
	if err != nil {
		return nil, err
	}
	if res.StatusCode != 101 {
		return nil, fmt.Errorf("status %d", res.StatusCode)
	}
	return &buffered{out, br}, nil
}

func join(c *testcontrol.Server, name string) *tsnet.Server {
	v := &tsnet.Server{Dir: *dir + "/" + name, Hostname: name, ControlURL: "http://" + *ip + ":9100", Logf: logger.Discard, UserLogf: logger.Discard, Ephemeral: true}
	if err := v.Start(); err != nil {
		log.Fatal(err)
	}
	lc := must(v.LocalClient())
	for {
		st, err := lc.StatusWithoutPeers(context.Background())
		if err == nil && st.AuthURL != "" {
			c.CompleteAuth(st.AuthURL)
		}
		if err == nil && st.BackendState == "NeedsMachineAuth" {
			n := c.Node(st.Self.PublicKey)
			n.MachineAuthorized = true
			c.UpdateNode(n)
		}
		if err == nil && st.BackendState == "Running" {
			return v
		}
		time.Sleep(200 * time.Millisecond)
	}
}
