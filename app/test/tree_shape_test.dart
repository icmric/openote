// What the sidebar can show (model/tree_shape.dart): groups at the top only,
// sections at the top or in one of those groups, and their pages.
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/model/models.dart';
import 'package:openote/model/tree_shape.dart';

void main() {
  TreeNode n(String id, NodeKind k, [String? parent]) =>
      TreeNode(id: id, kind: k, parentId: parent, title: id);

  test('a group inside a group, and all under it, is hidden', () {
    final tree = [
      n('g1', NodeKind.sectionGroup),
      n('s1', NodeKind.section, 'g1'),
      n('p1', NodeKind.page, 's1'),
      n('g2', NodeKind.sectionGroup, 'g1'),
      n('s2', NodeKind.section, 'g2'),
      n('p2', NodeKind.page, 's2'),
      n('s3', NodeKind.section),
      n('p3', NodeKind.page, 's3'),
    ];
    expect(hiddenInSidebar(tree), {'g2', 's2', 'p2'});
  });

  test('a page whose section is missing is hidden', () {
    expect(hiddenInSidebar([n('p', NodeKind.page, 'gone')]), {'p'});
  });
}
