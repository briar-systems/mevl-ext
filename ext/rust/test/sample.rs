//! lexer.rs: split a line into tokens
#![allow(dead_code)]
/* a block comment /* with one inside it */
   that still runs on here */
use std::collections::HashMap;
use std::fmt::{self, Display};

const MAX_DEPTH: usize = 1_000;
static GREETING: &str = "hello \"world\" \
    on a second line";
const MASK: u32 = 0xFF_u32 | 0b1010_1010 | 0o17;

macro_rules! square {
    ($x:expr) => { $x * $x };
}

thread_local! {
    static DEPTH: std::cell::Cell<usize> = const { std::cell::Cell::new(0) };
}

#[derive(Debug, Clone, PartialEq)]
pub enum Token<'a> {
    Word(&'a str),
    Number(f64),
    Quote(char),
}

/// A lexer over one line.
pub struct Lexer<'src, T: Display + 'static> {
    text: &'src str,
    seen: HashMap<&'src str, T>,
}

impl<'src, T: Display + 'static> Lexer<'src, T> {
    pub fn new(text: &'src str) -> Self {
        Self { text, seen: HashMap::new() }
    }

    fn longest<'a, 'b: 'a>(a: &'a str, b: &'b str) -> &'a str {
        if a.len() >= b.len() { a } else { b }
    }

    pub fn next(&mut self) -> Option<Token<'src>> {
        let c = self.text.chars().next()?;
        let token = match c {
            'a'..='z' | 'A'..='Z' | '_' => Token::Word(self.text),
            '\'' | '"' | '\\' | '\n' | '\x7f' | '\u{1F600}' => Token::Quote(c),
            'é' | '→' => Token::Quote(c),
            _ if c.is_ascii_digit() => Token::Number(1.5e-3 + 2.0_f64 + square!(3) as f64),
            _ => return None,
        };
        Some(token)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn raw_and_bytes() {
        let raw = r#"a "quoted" word"#;
        let deep = r##"one "# is not
            the end"##;
        let bytes = (b"bytes\n", br"raw\bytes", c"nul", cr#"raw "nul""#, b'x', b'\'', b'\\');
        let r#type = vec![1u8, 2, 3];
        'outer: for i in 0..10 {
            if i == MAX_DEPTH { break 'outer; }
        }
        let text = format!{"{}", DEPTH.with(|d| d.get())};
        assert_eq!(raw.len(), 15, "length of {raw} and {text}");
        println!("{:?} {deep} {bytes:?} {}", r#type, GREETING);
    }
}
