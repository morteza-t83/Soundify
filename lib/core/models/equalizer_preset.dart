enum EqualizerPreset {
  normal([0, 0, 0, 0, 0]),
  pop([-2, 2, 4, 2, -2]),
  rock([5, 2, -2, 2, 5]),
  classical([4, 2, -2, 2, 4]),
  jazz([3, 1, -1, 2, 3]),
  dance([5, 3, 0, 2, 4]);

  const EqualizerPreset(this.gains);

  static const frequencies = [60, 230, 910, 3600, 14000];
  final List<double> gains;
}
