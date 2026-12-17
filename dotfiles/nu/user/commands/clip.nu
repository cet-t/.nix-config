export def main [] {
  let s = ($in | to text | encode base64);
  print -n $"\e]52;c;($s)\a"
}
