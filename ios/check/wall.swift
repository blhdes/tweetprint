// Checks the search of the wall.
import Foundation

@main struct Check {
    static func main() {
        let post = (text: "Mi abuela nunca decía «te quiero».\nDecía «¿has comido?». #SantCugat", name: "Ángela Muñoz", handle: "ejemplo2")
        let cases: [(String, Bool)] = [
            ("abuela", true), ("ABUELA", true), ("decia", true), ("angela", true), ("Munoz", true), ("@ejemplo2", true), ("ejemplo2 abuela", true),
            ("#santcugat", true), ("  comido  ", true), ("abu", true), ("tren", false), ("abuela tren", false), ("@abuela", false)]
        let bad = cases.filter { Search.matches($0.0, text: post.text, name: post.name, handle: post.handle) != $0.1 }
        print(bad.isEmpty ? "OK" : "MAL: \(bad)")
        if !bad.isEmpty { exit(1) }
    }
}
