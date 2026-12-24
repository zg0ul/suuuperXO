/// The tabs in bar order. The Play tab keeps the path `/home`: invite links and leaving a match land there.
enum NavTab {
  play('/home'),
  puzzles('/puzzles'),
  locker('/locker'),
  me('/me');

  const NavTab(this.path);

  final String path;
}
