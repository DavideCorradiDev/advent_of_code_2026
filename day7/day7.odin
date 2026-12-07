package main

import "core:fmt"
import "core:os"
import "core:strconv"
import "core:strings"
import "core:time"

main :: proc() {
    run_test(challenge0, "day7/dummy.txt", [2]int{10185, 13797})
    run_test(challenge0, "day7/input.txt", [2]int{15794, 14080})

    // Not: -108, -254
    run_test(challenge1, "day7/input.txt", [2]int{})
}

run_test :: proc(
    fn: proc(instructions: map[string]Instruction) -> (ans: [2]int, ok: bool),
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

parse_input :: proc(content: []byte) -> map[string]Instruction {
    instructions: map[string]Instruction
    content_str := string(content)
    for line in strings.split_lines_iterator(&content_str) {
        node, instruction := parse_line(line)
        instructions[node] = instruction
    }
    return instructions
}

parse_line :: proc(s: string) -> (node: string, instruction: Instruction) {
    tokens := strings.fields(s)
    assert(len(tokens) >= 3)

    node = tokens[0]
    assert(tokens[1] == "is")

    if tokens[2] == "at" {
        assert(len(tokens) == 4)
        pos := parse_coords(tokens[3])
        instruction = Position{pos}
    } else if tokens[2] == "between" {
        assert(len(tokens) == 6)
        instruction = Between{tokens[3], tokens[5]}
        assert(tokens[4] == "and")
    } else {
        assert(len(tokens) == 5)
        offset := parse_coords(tokens[2])
        assert(tokens[3] == "from")
        instruction = Offset{offset, tokens[4]}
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

challenge0 :: proc(instructions: map[string]Instruction) -> (ans: [2]int, ok: bool) {
    values: map[string][2]int
    defer delete(values)

    shovel := eval(instructions, &values, "SHOVEL")

    return shovel, true
}

challenge1 :: proc(instructions: map[string]Instruction) -> (ans: [2]int, ok: bool) {
    values: map[string][2]int
    defer delete(values)

    x := eval(instructions, &values, "X")

    return x, true
}

eval :: proc(
    instructions: map[string]Instruction,
    values: ^map[string][2]int,
    node: string,
) -> [2]int {
    if node in values {
        return values[node]
    }

    instruction, ok := instructions[node]
    assert(ok)

    pos: [2]int
    switch op in instruction {
    case Position:
        pos = op.v
    case Offset:
        from := eval(instructions, values, op.node)
        pos = from + op.v
    case Between:
        a := eval(instructions, values, op.a)
        b := eval(instructions, values, op.b)
        pos = (a + b) / 2
    }

    values[node] = pos
    return pos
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
