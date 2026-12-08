package main

import "core:fmt"
import "core:math"
import "core:os"
import "core:strconv"
import "core:strings"
import "core:time"

main :: proc() {
    run_test(challenge0, "day7/dummy.txt", [2]int{10185, 13797})
    run_test(challenge0, "day7/input.txt", [2]int{15794, 14080})

    run_test(challenge1, "day7/input.txt", [2]int{11968, 14206})
}

run_test :: proc(
    fn: proc(instructions: map[string][dynamic]Instruction) -> (ans: [2]int, ok: bool),
    data_path: string,
    expected: [2]int,
) {
    // Read file
    content, io_err := os.read_entire_file(data_path, context.allocator)
    if io_err != nil {
        fmt.printfln("Failed to read input file '%v'", data_path)
        return
    }
    defer delete(content, context.allocator)

    instructions := parse_input(content)
    defer delete(instructions)

    // Run
    start := time.tick_now()
    ans, fn_ok := fn(instructions)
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

parse_input :: proc(content: []byte) -> map[string][dynamic]Instruction {
    instructions: map[string][dynamic]Instruction
    content_str := string(content)
    for line in strings.split_lines_iterator(&content_str) {
        parse_line(line, &instructions)
    }
    return instructions
}

parse_line :: proc(s: string, instructions: ^map[string][dynamic]Instruction) {
    tokens := strings.fields(s)
    assert(len(tokens) >= 3)

    node := tokens[0]
    assert(tokens[1] == "is")

    if node not_in instructions {
        instructions[node] = {}
    }

    if tokens[2] == "at" {
        assert(len(tokens) == 4)
        pos := parse_coords(tokens[3])
        append(&instructions[node], Position{pos})
    } else if tokens[2] == "between" {
        assert(len(tokens) == 6)
        assert(tokens[4] == "and")
        append(&instructions[node], Between{tokens[3], tokens[5]})
    } else {
        assert(len(tokens) == 5)
        assert(tokens[3] == "from")
        offset := parse_coords(tokens[2])
        append(&instructions[node], Offset{offset, tokens[4]})
    }

    return
}

parse_coords :: proc(s: string) -> [2]int {
    coords_str := strings.split(s, ",")
    assert(len(coords_str) == 2)
    pos: [2]int
    pos.x = strconv.parse_int(coords_str[0]) or_else 0
    pos.y = strconv.parse_int(coords_str[1]) or_else 0
    return pos
}

challenge0 :: proc(instructions: map[string][dynamic]Instruction) -> (ans: [2]int, ok: bool) {
    values: map[string][2]int
    defer delete(values)

    seen: map[string]struct{}
    defer delete(seen)

    return eval(instructions, &values, &seen, "SHOVEL")
}

challenge1 :: proc(instructions: map[string][dynamic]Instruction) -> (ans: [2]int, ok: bool) {
    return solve_linear(instructions, "X")
}

// Sadly Odin has no linear equation solver.
solve_linear :: proc(
    instructions: map[string][dynamic]Instruction,
    target: string,
) -> (
    ans: [2]int,
    ok: bool,
) {
    // 1. Map every unique node name to a column index 0 .. N-1
    node_idx: map[string]int
    defer delete(node_idx)

    get_id :: proc(node_idx: ^map[string]int, name: string) -> int {
        if id, exists := node_idx[name]; exists {
            return id
        }
        id := len(node_idx)
        node_idx[name] = id
        return id
    }

    for node, rules in instructions {
        get_id(&node_idx, node)
        for inst in rules {
            switch op in inst {
            case Position:
            case Offset:
                get_id(&node_idx, op.node)
            case Between:
                get_id(&node_idx, op.a)
                get_id(&node_idx, op.b)
            }
        }
    }

    target_id, has_target := node_idx[target]
    if !has_target do return 0, false

    n := len(node_idx)

    // 2. Build linear equations: sum(coeffs[i] * node[i]) = rhs
    Row :: struct {
        coeffs: []f64,
        rhs:    [2]f64,
    }
    rows: [dynamic]Row
    defer {
        for r in rows do delete(r.coeffs)
        delete(rows)
    }

    Term :: struct {
        id: int,
        c:  f64,
    }
    add_eq :: proc(rows: ^[dynamic]Row, n: int, terms: []Term, rhs: [2]f64) {
        coeffs := make([]f64, n)
        for t in terms {
            coeffs[t.id] += t.c
        }
        append(rows, Row{coeffs, rhs})
    }

    for node, rules in instructions {
        u := node_idx[node]
        for inst in rules {
            switch op in inst {
            case Position:
                add_eq(&rows, n, {{u, 1}}, {f64(op.v.x), f64(op.v.y)})
            case Offset:
                v := node_idx[op.node]
                add_eq(&rows, n, {{u, 1}, {v, -1}}, {f64(op.v.x), f64(op.v.y)})
            case Between:
                a := node_idx[op.a]
                b := node_idx[op.b]
                add_eq(&rows, n, {{u, 2}, {a, -1}, {b, -1}}, {0, 0})
            }
        }
    }

    // 3. Gauss-Jordan elimination with partial pivoting
    m := len(rows)
    pivot_row := 0
    for col in 0 ..< n {
        best := -1
        best_val := 1e-9
        for r in pivot_row ..< m {
            val := math.abs(rows[r].coeffs[col])
            if val > best_val {
                best_val = val
                best = r
            }
        }
        if best == -1 do continue

        rows[pivot_row], rows[best] = rows[best], rows[pivot_row]

        piv := rows[pivot_row].coeffs[col]
        for c in col ..< n {
            rows[pivot_row].coeffs[c] /= piv
        }
        rows[pivot_row].rhs /= piv

        for r in 0 ..< m {
            if r == pivot_row do continue
            factor := rows[r].coeffs[col]
            if math.abs(factor) < 1e-12 do continue
            for c in col ..< n {
                rows[r].coeffs[c] -= factor * rows[pivot_row].coeffs[c]
            }
            rows[r].rhs -= factor * rows[pivot_row].rhs
        }

        pivot_row += 1
        if pivot_row == m do break
    }

    // 4. Extract solved value for `target`
    for r in 0 ..< pivot_row {
        if math.abs(rows[r].coeffs[target_id] - 1.0) < 1e-6 {
            unique := true
            for c in 0 ..< n {
                if c != target_id && math.abs(rows[r].coeffs[c]) > 1e-6 {
                    unique = false
                    break
                }
            }
            if unique {
                return {int(math.round(rows[r].rhs.x)), int(math.round(rows[r].rhs.y))}, true
            }
        }
    }

    return 0, false
}

eval :: proc(
    instructions: map[string][dynamic]Instruction,
    values: ^map[string][2]int,
    seen: ^map[string]struct{},
    node: string,
) -> (
    [2]int,
    bool,
) {
    if node in values {
        return values[node], true
    }
    if node in seen {
        return 0, false
    }

    seen[node] = {}
    defer delete_key(seen, node)

    node_instructions, ok := instructions[node]
    assert(ok)

    pos: [2]int
    for instruction in node_instructions {
        switch op in instruction {
        case Position:
            pos = op.v
        case Offset:
            from, ok := eval(instructions, values, seen, op.node)
            if !ok do continue
            pos = from + op.v
        case Between:
            a, a_ok := eval(instructions, values, seen, op.a)
            if !a_ok do continue
            b, b_ok := eval(instructions, values, seen, op.b)
            if !b_ok do continue
            pos = (a + b) / 2
        }
        values[node] = pos
        return pos, true
    }

    return 0, false
}

Position :: struct {
    v: [2]int,
}

Offset :: struct {
    v:    [2]int,
    node: string,
}

Between :: struct {
    a: string,
    b: string,
}

Instruction :: union {
    Position,
    Offset,
    Between,
}
