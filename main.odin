package game

import "core:thread"
import "core:fmt"
import rl "vendor:raylib"
import "core:time"
import "core:math/rand"
//import "core:strings"
//import "core:strconv"


WINDOW_H :: 900
WINDOW_W :: 1600
MATRIX_H :: 90
MATRIX_W :: 160

Game_speed :: enum i64 {
    NORMAL = 100_000_000,
    DOUBLE = 50_000_000,
    QUADRUPLE = 25_000_000,
    MAX = 16_666_666,
    CRAZY = 1,
}

main :: proc() {
	rl.SetConfigFlags({.VSYNC_HINT})
	rl.InitWindow(WINDOW_W,WINDOW_H,"Game of life")

	curr_matrix : [MATRIX_H][MATRIX_W]bool
    curr_generation := 0
    paused := true
    one_tick := false

    last_logic_update : time.Time
    tick_delay := time.Duration(Game_speed.NORMAL)

    // seed a test oscillator
    curr_matrix[45][80] = true
    curr_matrix[45][81] = true
    curr_matrix[45][79] = true

    curr_matrix[5][5] = true
    curr_matrix[6][6] = true
    curr_matrix[7][6] = true
    curr_matrix[7][5] = true
    curr_matrix[7][4] = true


    //curr_matrix = give_random_seed(8)

	for !rl.WindowShouldClose() {
        if rl.IsKeyPressedRepeat(rl.KeyboardKey.RIGHT) || rl.IsKeyPressed(rl.KeyboardKey.RIGHT) {
            paused = false
            one_tick = true
        }

        if rl.IsKeyPressed(rl.KeyboardKey.SPACE) {
            if !paused {
                paused = true
            } else if paused {
                paused = false
                one_tick = false
            }
            fmt.println(paused)
        }
        if rl.IsKeyPressed(rl.KeyboardKey.ONE) {
            tick_delay = time.Duration(Game_speed.NORMAL)
        }
        if rl.IsKeyPressed(rl.KeyboardKey.TWO) {
            tick_delay = time.Duration(Game_speed.DOUBLE)
        }
        if rl.IsKeyPressed(rl.KeyboardKey.THREE) {
            tick_delay = time.Duration(Game_speed.QUADRUPLE)
        }
        if rl.IsKeyPressed(rl.KeyboardKey.FOUR) {
            tick_delay = time.Duration(Game_speed.QUADRUPLE)
        }


        //TODO: Mouse should take into account drag between frames
        if rl.IsMouseButtonDown(rl.MouseButton.LEFT) {
            //fmt.println(rl.GetMouseX(),rl.GetMouseY())
            ressurect_cell_at(&curr_matrix, int(rl.GetMouseX()), int(rl.GetMouseY()))
        }



        if !paused && time.since(last_logic_update) > tick_delay{
            last_logic_update = time.now()
            curr_matrix = proces_matrix(curr_matrix)
            curr_generation += 1
        }
        
        if one_tick {
            paused = true
        }

        // TODO: Draw the generation number on screen
        rl.BeginDrawing()
        rl.DrawRectangle(0,0,WINDOW_W,WINDOW_H,rl.BLACK)
        draw_matrix(curr_matrix,rl.GREEN)
        rl.DrawFPS(100,100)
        rl.EndDrawing()
        
	}

	rl.CloseWindow()
}


proces_matrix :: proc(curr_matrix: [MATRIX_H][MATRIX_W]bool) -> [MATRIX_H][MATRIX_W]bool{
    new_matrix : [MATRIX_H][MATRIX_W]bool
    for i := 0; i < MATRIX_H; i += 1 {
        for j := 0; j < MATRIX_W; j += 1 {
            neighbours_alive := count_cell_neighbours(curr_matrix,i,j)
            if neighbours_alive < 2 && curr_matrix[i][j] {
                new_matrix[i][j] = false     
            } else if (neighbours_alive == 2 || neighbours_alive == 3) && curr_matrix[i][j] {
                new_matrix[i][j] = true
            } else if neighbours_alive > 3 && curr_matrix[i][j]{
                new_matrix[i][j] = false
            } else if !curr_matrix[i][j] && neighbours_alive == 3 { 
                new_matrix[i][j] = true
            }
        }
    }
    return new_matrix
}

count_cell_neighbours :: proc(board: [MATRIX_H][MATRIX_W]bool, x: int, y: int) -> int {
    count := 0
    if x > 0 && y > 0 && board[x-1][y-1] {
        count += 1
    }
    if x > 0 && board[x-1][y] {
        count += 1
    }
    if x > 0 && y < MATRIX_W -1 && board[x-1][y+1] {
        count += 1
    }
    if y > 0 && board[x][y-1] {
        count += 1
    }
    if y < MATRIX_W -1 && board[x][y+1] {
        count += 1
    }
    if x < MATRIX_H -1 && y > 0 && board[x+1][y-1] {
        count += 1
    }
    if x < MATRIX_H -1 && board[x+1][y] {
        count += 1
    }
    if x < MATRIX_H -1 && y < MATRIX_W -1 && board[x+1][y+1] {
        count += 1
    }
    return count
}


draw_matrix :: proc(curr_matrix: [MATRIX_H][MATRIX_W]bool, cell_color: rl.Color) {
    cell_H : i32 = WINDOW_H / MATRIX_H
    cell_W : i32 = WINDOW_W / MATRIX_W
    for i : i32 = 0; i < MATRIX_H; i += 1 {
        for j : i32 = 0; j < MATRIX_W; j += 1 {
            if curr_matrix[i][j] {
                rl.DrawRectangle(j * cell_W, i * cell_H, cell_W, cell_H, cell_color)
            }
        }
    }

}

give_random_seed :: proc(chance: int) -> [MATRIX_H][MATRIX_W]bool {
    new_matrix : [MATRIX_H][MATRIX_W]bool
    for i : i32 = 0; i < MATRIX_H; i += 1 {
        for j : i32 = 0; j < MATRIX_W; j += 1 {
            if rand.int_max(chance) == 0 {
                new_matrix[i][j] = true
            }
        }
    }    
    return new_matrix
}

ressurect_cell_at :: proc(curr_matrix: ^[MATRIX_H][MATRIX_W]bool, x: int, y: int) {
    cell_W : int = x /(WINDOW_H / MATRIX_H)
    cell_H : int = y /(WINDOW_W / MATRIX_W)
    //fmt.println((x/cell_H),(y/cell_W))
    curr_matrix[clamp(cell_H,0,MATRIX_H - 1)][clamp(cell_W, 0, MATRIX_W - 1)] = true

}