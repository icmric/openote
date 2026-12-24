The web viewer's files go here before the image is built (docs/server/27). The release pipeline unzips
`openote-viewer-<version>.zip` (checked against the signed `SHA256SUMS`) into this folder, then runs
`docker build`. With nothing here the image carries no viewer, and the server works as before.
