
package main

import "core:fmt"
import "core:os"
import "core:slice"
import "core:strings"
import "core:time"

main :: proc() {
    run_test(challenge0, "day4/dummy0.txt", 16)
    run_test(challenge0, "day4/input.txt", 8001)

    run_test(challenge1, "day4/dummy1.txt", 16)
    run_test(challenge1, "day4/input.txt", 1597)
}

run_test :: proc(
    fn: proc(barcodes: [dynamic][dynamic]rune) -> (ans: int, ok: bool),
    data_path: string,
    expected: int,
) {
    // Read file
    content, io_err := os.read_entire_file(data_path, context.allocator)
    if io_err != nil {
        fmt.printfln("Failed to read input file '%v'", data_path)
        return
    }
    defer delete(content, context.allocator)

    content_str := string(content)
    lines := strings.split_lines(content_str)
    defer delete(lines)

    barcodes: [dynamic][dynamic]rune
    cols := len(lines[0])
    defer delete(barcodes)
    for line in lines {
        row: [dynamic]rune
        for c in line {
            append(&row, c)
        }
        append(&barcodes, row)
    }

    // Run
    start := time.tick_now()
    ans, ok := fn(barcodes)
    elapsed := time.tick_since(start)

    // Report result
    if !ok {
        fmt.printfln("Error (took: %v)", elapsed)
    } else if ans == expected {
        fmt.printfln("Correct answer (was: %v, expected: %v, took: %v)", ans, expected, elapsed)
    } else {
        fmt.printfln("Incorrect answer (was: %v, expected: %v, took: %v)", ans, expected, elapsed)
    }
}

challenge0 :: proc(barcodes: [dynamic][dynamic]rune) -> (ans: int, ok: bool) {
    ans = 0
    ok = true

    for barcode in barcodes {
        ans += count_instructions(barcode[:])
    }

    return
}

challenge1 :: proc(barcodes: [dynamic][dynamic]rune) -> (ans: int, ok: bool) {
    ans = 0
    ok = true

    barcode: [dynamic]rune
    defer delete(barcode)
    for b in barcodes {
        append(&barcode, ..b[:])
    }

    ans = count_instructions(barcode[:])

    return
}

count_instructions :: proc(b: []rune) -> int {
    for i in 1 ..< len(b) {
        p := slice.clone(b[:i])
        defer delete(p)
        if barcode_matches_pattern(b[i:], p) {
            return i
        }
    }
    return len(b)
}

barcode_matches_pattern :: proc(b: []rune, p: []rune) -> bool {
    for bv, bi in b {
        if bv == '?' do continue
        pi := bi % len(p)
        pv := p[pi]
        if pv == '?' {
            p[pi] = bv
        } else if pv != bv {
            return false
        }
    }
    return true
}
