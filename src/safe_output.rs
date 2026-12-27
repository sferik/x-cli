use std::io::{self, Write};

/// Writes text without its control characters, apart from newlines and tabs.
///
/// Posts, names, bios and messages are written by other people, and a
/// terminal acts on the escape sequences in them: one can clear the screen,
/// change the window's title or, in some terminals, set the clipboard.
/// Without its escape character, the rest of a sequence is only text.
pub(crate) struct SafeWriter<'a> {
    inner: &'a mut dyn Write,
    /// Whether to write everything as it is.
    verbatim: bool,
    /// Whether the last byte was 0xC2, which starts U+0080 to U+00BF in
    /// UTF-8. The first half of those are control characters too, so it's
    /// held until the next byte says which this is.
    held: bool,
}

const HELD: u8 = 0xC2;

impl<'a> SafeWriter<'a> {
    pub(crate) fn new(inner: &'a mut dyn Write, verbatim: bool) -> Self {
        Self {
            inner,
            verbatim,
            held: false,
        }
    }
}

impl Write for SafeWriter<'_> {
    fn write(&mut self, buf: &[u8]) -> io::Result<usize> {
        if self.verbatim {
            return self.inner.write(buf);
        }

        let mut safe = Vec::with_capacity(buf.len() + 1);
        for &byte in buf {
            if std::mem::take(&mut self.held) {
                if matches!(byte, 0x80..=0x9F) {
                    continue;
                }
                safe.push(HELD);
            }
            match byte {
                HELD => self.held = true,
                b'\n' | b'\t' => safe.push(byte),
                _ if byte.is_ascii_control() => {}
                _ => safe.push(byte),
            }
        }
        self.inner.write_all(&safe)?;
        Ok(buf.len())
    }

    fn flush(&mut self) -> io::Result<()> {
        self.inner.flush()
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn written(chunks: &[&[u8]], verbatim: bool) -> String {
        let mut out = Vec::new();
        let mut writer = SafeWriter::new(&mut out, verbatim);
        for chunk in chunks {
            writer.write_all(chunk).expect("a Vec takes every write");
        }
        String::from_utf8(out).expect("valid utf8")
    }

    #[test]
    fn drops_control_characters() {
        let text = "a\u{1b}[2J\u{1b}]0;title\u{7}b\rc\u{0}\u{7f}\u{80}\u{9b}31m\u{9f}d";
        assert_eq!(written(&[text.as_bytes()], false), "a[2J]0;titlebc31md");
    }

    #[test]
    fn keeps_newlines_tabs_and_other_text() {
        let text = "one\ttwo\nñ é \u{a0}© ¿ あ 🎉";
        assert_eq!(written(&[text.as_bytes()], false), text);
    }

    #[test]
    fn finds_a_character_split_between_writes() {
        assert_eq!(written(&[b"a\xC2", b"\x9Bb"], false), "ab");
        assert_eq!(written(&[b"a\xC2", b"\xA9b"], false), "a©b");
    }

    #[test]
    fn writes_verbatim_when_asked() {
        let text = "a\u{1b}[2J\u{9b}b";
        assert_eq!(written(&[text.as_bytes()], true), text);
    }

    #[test]
    fn flushes_what_it_writes_to() {
        struct Flushed(bool);
        impl Write for Flushed {
            fn write(&mut self, buf: &[u8]) -> io::Result<usize> {
                Ok(buf.len())
            }
            fn flush(&mut self) -> io::Result<()> {
                self.0 = true;
                Ok(())
            }
        }
        let mut inner = Flushed(false);
        SafeWriter::new(&mut inner, false).flush().expect("flushes");
        assert!(inner.0);
    }
}
