use std::io::{Read, Write};

fn main() -> std::io::Result<()> {
    let mut buf = Vec::new();
    std::io::stdin().read_to_end(&mut buf)?;
    std::io::stdout().write_all(&buf)?;
    Ok(())
}
