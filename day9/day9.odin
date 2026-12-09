package main

import "core:container/queue"
import "core:fmt"
import "core:os"
import "core:slice"
import "core:time"

main :: proc() {
    run_test(challenge0, "day9/dummy.txt", 290521)
    run_test(challenge0, "day9/input.txt", 7991196083)

    run_test(challenge1, "day9/dummy.txt", 662985)
    // run_test(challenge1, "day9/input.txt", 2379)
}

run_test :: proc(fn: proc(g: Grid) -> (ans: int, ok: bool), data_path: string, expected: int) {
    // Read file
    content, io_err := os.read_entire_file(data_path, context.allocator)
    if io_err != nil {
        fmt.printfln("Failed to read input file '%v'", data_path)
        return
    }
    defer delete(content, context.allocator)

    g := parse_input(content)
    defer grid_destroy(g)

    // Run
    start := time.tick_now()
    ans, fn_ok := fn(g)
    elapsed := time.tick_since(start)

    // Report result
    if !fn_ok {
        fmt.printfln("Error (took: %v)", elapsed)
    } else if ans == expected {
        fmt.printfln("Correct answer (was: %v, expected: %v, took: %v)", ans, expected, elapsed)
    } else {
        fmt.printfln("Incorrect answer (was: %v, expected: %v, took: %v)", ans, expected, elapsed)
    }
}

parse_input :: proc(content: []byte) -> Grid {
    g: Grid
    v: [dynamic][dynamic]rune

    i := 0
    for i < len(content) {
        row: [dynamic]rune
        for i < len(content) && content[i] != '\n' {
            append(&row, rune(content[i]))
            i += 1
        }
        append(&v, row)
        i += 1
    }

    grid_init(&g, v)

    return g
}

challenge0 :: proc(g: Grid) -> (ans: int, ok: bool) {
    g := g
    grid_fill(&g)
    ans = calc_value(g)
    ok = true
    return
}

challenge1 :: proc(g: Grid) -> (ans: int, ok: bool) {
    g := g
    grid_fill(&g)
    grid_print(g, true)
    ans = calc_value(g)
    ok = true
    return
}

Grid :: struct {
    v:  [dynamic][dynamic]rune,
    rc: int,
    cc: int,
}

grid_init :: proc(g: ^Grid, v: [dynamic][dynamic]rune) {
    g.v = v
    g.rc = len(v)
    assert(g.rc > 0)
    g.cc = len(v[0])
    assert(g.cc > 0)
    for row in g.v {
        assert(len(row) == g.cc)
    }
}

grid_destroy :: proc(g: Grid) {
    for row in g.v {
        delete(row)
    }
    delete(g.v)
}

grid_fill :: proc(g: ^Grid) {
    Coord :: struct {
        r: int,
        c: int,
    }

    try_deduce :: proc(g: ^Grid, q: ^queue.Queue(Coord), r, c: int) {
        if v, is_new := grid_deduce(g^, r, c); is_new {
            g.v[r][c] = v
            queue.push_back(q, Coord{r, c})
        }
    }

    q: queue.Queue(Coord)
    queue.init(&q)
    defer queue.destroy(&q)

    for r in 0 ..< g.rc {
        for c in 0 ..< g.cc {
            try_deduce(g, &q, r, c)
            for queue.len(q) > 0 {
                curr := queue.pop_front(&q)
                try_deduce(g, &q, curr.r - 1, curr.c)
                try_deduce(g, &q, curr.r + 1, curr.c)
                try_deduce(g, &q, curr.r, curr.c - 1)
                try_deduce(g, &q, curr.r, curr.c + 1)
            }
        }
    }
}

grid_deduce :: proc(g: Grid, r, c: int) -> (rune, bool) {
    if r < 0 || r >= g.rc || c < 0 || c >= g.cc {
        return '#', false
    }
    if !is_broken(g.v[r][c]) {
        return g.v[r][c], false
    }

    d: [dynamic]Direction
    defer delete(d)
    b: [dynamic]Direction
    defer delete(b)

    if r > 0 {
        v := g.v[r - 1][c]
        dir := Direction.Top
        if is_broken(v) do append(&b, dir)
        else if is_fixed(v, opposite(dir)) do append(&d, dir)
    }
    if r < g.rc - 1 {
        v := g.v[r + 1][c]
        dir := Direction.Bottom
        if is_broken(v) do append(&b, dir)
        else if is_fixed(v, opposite(dir)) do append(&d, dir)
    }
    if c > 0 {
        v := g.v[r][c - 1]
        dir := Direction.Left
        if is_broken(v) do append(&b, dir)
        else if is_fixed(v, opposite(dir)) do append(&d, dir)
    }
    if c < g.cc - 1 {
        v := g.v[r][c + 1]
        dir := Direction.Right
        if is_broken(v) do append(&b, dir)
        else if is_fixed(v, opposite(dir)) do append(&d, dir)
    }

    if len(d) < 2 {
        for v in b {
            append(&d, v)
        }
    }

    if len(d) != 2 {
        return g.v[r][c], false
    }

    slice.sort(d[:])

    if d[0] == .Top && d[1] == .Bottom do return '|', true
    if d[0] == .Top && d[1] == .Left do return 'J', true
    if d[0] == .Top && d[1] == .Right do return 'L', true
    if d[0] == .Bottom && d[1] == .Left do return '7', true
    if d[0] == .Bottom && d[1] == .Right do return 'F', true
    if d[0] == .Left && d[1] == .Right do return '-', true

    return '.', false
}

Direction :: enum {
    Top,
    Bottom,
    Left,
    Right,
}

opposite :: proc(d: Direction) -> Direction {
    switch d {
    case .Top:
        return .Bottom
    case .Bottom:
        return .Top
    case .Left:
        return .Right
    case .Right:
        return .Left
    }
    return nil
}

is_fixed :: proc(r: rune, d: Direction) -> bool {
    switch d {
    case .Top:
        return r == 'L' || r == 'J' || r == '|'
    case .Bottom:
        return r == '7' || r == 'F' || r == '|'
    case .Left:
        return r == '7' || r == 'J' || r == '-'
    case .Right:
        return r == 'L' || r == 'F' || r == '-'
    }
    return false
}

is_broken :: proc(r: rune) -> bool {
    return r == '.'
}

calc_value :: proc(g: Grid) -> int {
    value_map := make(map[rune]int)
    defer delete(value_map)

    value_map['|'] = 2
    value_map['-'] = 3
    value_map['F'] = 5
    value_map['7'] = 7
    value_map['L'] = 11
    value_map['J'] = 13

    ans := 0
    for r in 0 ..< g.rc {
        for c in 0 ..< g.cc {
            ans += value_map[g.v[r][c]] * (1 + r + 1000 * c)
        }
    }

    return ans
}

grid_print :: proc(g: Grid, transform: bool) {
    for row in g.v {
        for v in row {
            vt := v
            if transform {
                switch v {
                case 'F':
                    vt = '┌'
                case '7':
                    vt = '┐'
                case 'J':
                    vt = '┘'
                case 'L':
                    vt = '└'
                case '|':
                    vt = '│'
                case '-':
                    vt = '─'
                case '.':
                    vt = '·'
                case '#':
                    vt = '░'
                case:
                    vt = v
                }
            }
            fmt.printf("%v", vt)
        }
        fmt.printf("\n")
    }

}
