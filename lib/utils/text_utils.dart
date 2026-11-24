String normalizeSearchText(String input) {
  const accented = 'áàäâéèëêíìïîóòöôúùüûñçćčłžš';
  const plain = 'aaaaeeeeiiiioooouuuunccclzs';
  final lower = input.toLowerCase();
  final buf = StringBuffer();
  for (var i = 0; i < lower.length; i++) {
    final ch = lower[i];
    final idx = accented.indexOf(ch);
    buf.write(idx >= 0 ? plain[idx] : ch);
  }
  return buf.toString();
}
