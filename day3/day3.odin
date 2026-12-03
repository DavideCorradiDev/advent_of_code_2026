package main

import "core:fmt"
import "core:os"
import "core:slice"
import "core:strings"
import "core:time"

main :: proc() {
    run_test(challenge0, "day3/dummy0.txt", 1)
    run_test(challenge0, "day3/dummy1.txt", 2)
    run_test(challenge0, "day3/dummy2.txt", 5)
    run_test(challenge0, "day3/dummy3.txt", 30)
    run_test(challenge0, "day3/input.txt", 288)

    run_test(challenge1, "day3/dummy4.txt", 1)
    run_test(challenge1, "day3/dummy5.txt", 6)
    run_test(challenge1, "day3/dummy6.txt", 5)
    run_test(challenge1, "day3/dummy7.txt", 196)
    run_test(challenge1, "day3/input.txt", 1164)
}

run_test :: proc(
    fn: proc(data: [dynamic][dynamic]rune) -> (ans: int, ok: bool),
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

    grid: [dynamic][dynamic]rune
    cols := len(lines[0])
    defer delete(grid)
    for line in lines {
        if len(line) != cols {
            continue
        }
        row: [dynamic]rune
        for c in line {
            append(&row, c)
        }
        append(&grid, row)
    }

    // Run
    start := time.tick_now()
    ans, ok := fn(grid)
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

challenge0 :: proc(grid: [dynamic][dynamic]rune) -> (ans: int, ok: bool) {
    ans = 0
    ok = true

    for row, row_i in grid {
        for a, col_i in row {
            if a == '#' {
                for b, offset in row[(col_i + 1):] {
                    length := offset + 1
                    if b == '#' {
                        next_row_i := row_i + length
                        if next_row_i < len(grid) {
                            if grid[next_row_i][col_i] == '#' &&
                               grid[next_row_i][col_i + length] == '#' {
                                ans += 1
                            }
                        }
                    }
                }
            }
        }
    }
    return
}

challenge1 :: proc(grid: [dynamic][dynamic]rune) -> (ans: int, ok: bool) {
    ans = 0
    ok = true

    for row, r1 in grid {
        for a, c1 in row {
            if a == '#' {
                for r2 in r1 ..< len(grid) {
                    for c2 in (c1 + 1) ..< len(row) {
                        dr := r2 - r1
                        dc := c2 - c1
                        length := dr + dc
                        b := grid[r2][c2]
                        if b == '#' {
                            r3 := r2 + dc
                            c3 := c2 - dr
                            if r3 < 0 ||
                               r3 >= len(grid) ||
                               c3 < 0 ||
                               c3 >= len(row) ||
                               grid[r3][c3] != '#' {
                                continue
                            }

                            r4 := r3 - dr
                            c4 := c3 - dc
                            if r4 < 0 ||
                               r4 >= len(grid) ||
                               c4 < 0 ||
                               c4 >= len(row) ||
                               grid[r4][c4] != '#' {
                                continue
                            }
                            ans += 1
                        }
                    }
                }
            }
        }
    }

    return
}
