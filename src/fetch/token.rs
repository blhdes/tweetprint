//! The `token` X's syndication endpoint wants with each request.
//! This mirrors how X's embed script makes it (from the tweet ID).
//! Right now the server only checks that it exists.

pub(super) fn token(id: &str) -> String {
    let n: f64 = id.parse().unwrap_or(0.0);
    let x = n / 1e15 * std::f64::consts::PI;
    let (integer, fraction) = js_base36_parts(x);
    let digits: String = fraction.iter().filter_map(|d| std::char::from_digit(*d, 36)).collect();
    format!("{}{digits}", to_base36(integer)).replace('0', "")
}

/// Same digits JavaScript's `x.toString(36)` gives: it stops once the
/// remaining digits would be below the float's precision, then rounds.
fn js_base36_parts(x: f64) -> (u64, Vec<u32>) {
    let mut integer = x.trunc() as u64;
    let mut fraction = x.fract();
    let mut delta = (0.5 * (f64::from_bits(x.to_bits() + 1) - x)).max(f64::from_bits(1));
    let mut digits: Vec<u32> = Vec::new();
    while fraction >= delta {
        fraction *= 36.0;
        delta *= 36.0;
        let digit = fraction.trunc() as u32;
        digits.push(digit);
        fraction -= digit as f64;
        let round_up = fraction > 0.5 || (fraction == 0.5 && digit % 2 == 1);
        if round_up && fraction + delta > 1.0 {
            // Carry the +1 leftwards, dropping digits that overflow.
            loop {
                match digits.pop() {
                    None => {
                        integer += 1;
                        break;
                    }
                    Some(d) if d + 1 < 36 => {
                        digits.push(d + 1);
                        break;
                    }
                    Some(_) => {}
                }
            }
            break;
        }
    }
    (integer, digits)
}

fn to_base36(mut n: u64) -> String {
    let mut digits = Vec::new();
    loop {
        digits.push(std::char::from_digit((n % 36) as u32, 36).unwrap_or('0'));
        n /= 36;
        if n == 0 {
            break;
        }
    }
    digits.iter().rev().collect()
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn token_matches_x_embed_script() {
        // Values computed with the same formula in JavaScript.
        assert_eq!(token("440322224407314432"), "12fb9qdo78ad");
        assert_eq!(token("1585841080431321088"), "3ue2efeb2g");
    }
}
