const CELL_WIDTH = 5
const CELL_HEIGHT = 5
const COUNT_CELL_X = 300
const COUNT_CELL_Y = 140
const FPS = 60
const FRAME_DURATION = 1000 / FPS

class Cell {
    constructor(ctx, x, y) {
        this.ctx = ctx
        this.x = x
        this.y = y
        this.isAlive = false
        this.nextIsAlive = false
    }

    draw() {
        this.ctx.fillStyle = this.isAlive ? "#FFFFFF" : "#000000"
        this.ctx.fillRect(
            this.x * CELL_WIDTH,
            this.y * CELL_HEIGHT,
            CELL_WIDTH,
            CELL_HEIGHT
        )
    }

    toggle() {
        this.isAlive = !this.isAlive
    }
}

class App {
    constructor() {
        this.canvas = document.getElementById("canvas")
        this.ctx = this.canvas.getContext("2d")
        this.isRunning = false
        this.lastCellUpdated = null

        this.canvas.width = CELL_WIDTH * COUNT_CELL_X
        this.canvas.height = CELL_HEIGHT * COUNT_CELL_Y

        this.cells = []

        this.emptyCells()
        this.installEvents()
        this.draw()
    }

    emptyCells(alt=false) {
        this.cells = []
        for (let y = 0; y < COUNT_CELL_Y; y++) {
            for (let x = 0; x < COUNT_CELL_X; x++) {
                const cell = new Cell(this.ctx, x, y)
                this.cells.push(cell)

                if (alt) {
                    if (x == Math.floor(COUNT_CELL_X / 2)) {
                        cell.isAlive = true
                    }
                }
            }
        }
    }

    installEvents() {
        const toggleCell = (x, y, cmpLastCell = true) => {
            if (cmpLastCell && this.lastCellUpdated && this.lastCellUpdated[0] === x && this.lastCellUpdated[1] == y) {
                return
            }

            const cell = this.getCell(x, y)
            if (cell === null) {
                return
            }

            cell.toggle()

            this.lastCellUpdated = [x, y]
        }

        let isDrawing = false
        document.addEventListener("mousedown", e => {
            if (e.button !== 0) {
                return
            }

            isDrawing = true

            const rect = this.canvas.getBoundingClientRect()

            const x = Math.floor((e.clientX - rect.left) / CELL_WIDTH)
            const y = Math.floor((e.clientY - rect.top) / CELL_HEIGHT)

            toggleCell(x, y, false)
        })
        document.addEventListener("mouseup", () => {
            isDrawing = false
        })
        document.addEventListener("mousemove", e => {
            if (!isDrawing) {
                return
            }

            const rect = this.canvas.getBoundingClientRect()

            const x = Math.floor((e.clientX - rect.left) / CELL_WIDTH)
            const y = Math.floor((e.clientY - rect.top) / CELL_HEIGHT)

            toggleCell(x, y)
        })
        document.addEventListener("keydown", (e) => {
            if (e.key === "r") {
                this.emptyCells()
                this.isRunning = false
            }
            if (e.key === "a") {
                this.emptyCells(true)
                this.isRunning = false
            }
            if (e.key === " ") {
                this.isRunning = !this.isRunning
            }
        })
    }

    getCell(x, y) {
        if (x < 0 || y < 0 || x >= COUNT_CELL_X || y >= COUNT_CELL_Y) {
            return null
        }
        return this.cells[x + y * COUNT_CELL_X]
    }

    isAliveCell(x, y) {
        const cell = this.getCell(x, y)
        if (cell === null) {
            return false
        }

        const neighborCoords = [
            { x: x - 1, y: y - 1 },
            { x: x, y: y - 1 },
            { x: x + 1, y: y - 1 },
            { x: x + 1, y: y },
            { x: x + 1, y: y + 1 },
            { x: x, y: y + 1 },
            { x: x - 1, y: y + 1 },
            { x: x - 1, y: y },
        ]

        let aliveCount = 0
        for (const neighborCoord of neighborCoords) {
            const neighborCell = this.getCell(neighborCoord.x, neighborCoord.y)
            if (neighborCell === null) {
                continue
            }
            aliveCount += !!neighborCell.isAlive
            if (aliveCount > 3) {
                return false
            }
        }

        return cell.isAlive ? aliveCount >= 2 : aliveCount === 3
    }

    update() {
        if (!this.isRunning) {
            return
        }

        for (const cell of this.cells) {
            cell.nextIsAlive = this.isAliveCell(cell.x, cell.y)
        }
        for (const cell of this.cells) {
            cell.isAlive = cell.nextIsAlive
        }
    }

    draw() {
        for (const cell of this.cells) {
            cell.draw()
        }
    }
}

function main() {
    const app = new App()

    let lastFrame = 0
    function mainLoop(timestamp) {
        requestAnimationFrame(mainLoop)

        const delta = timestamp - lastFrame

        if (delta < FRAME_DURATION) {
            return
        }

        lastFrame = timestamp

        app.update()
        app.draw()
    }

    requestAnimationFrame(mainLoop)
}

main()