export def clip [] {
  let s = ($in | to text | encode base64);
  print -n $"\e]52;c;($s)\a"
}
