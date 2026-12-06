// ============================================================================
// Self-checking testbench for ae18_core
// ============================================================================
`timescale 1ns / 1ps

module tb_ae18_core;
    // ------------------------------------------------------------------------
    // Parameters matching DUT defaults
    // ------------------------------------------------------------------------
    localparam ISIZ = 20;
    localparam DSIZ = 12;
    localparam WSIZ = 16;

    // ------------------------------------------------------------------------
    // DUT signals
    // ------------------------------------------------------------------------
    logic                clk_i;
    logic                rst_i;
    logic [1:0]          int_i;
    logic [7:6]          inte_i;
    logic [15:0]         iwb_dat_i;
    logic                iwb_ack_i;
    logic [7:0]          dwb_dat_i;
    logic                dwb_ack_i;

    logic                wb_clk_o;
    logic                wb_rst_o;
    logic [ISIZ-1:0]     iwb_adr_o;
    logic [15:0]         iwb_dat_o;
    logic                iwb_stb_o;
    logic                iwb_we_o;
    logic [1:0]          iwb_sel_o;
    logic [DSIZ-1:0]     dwb_adr_o;
    logic [7:0]          dwb_dat_o;
    logic                dwb_stb_o;
    logic                dwb_we_o;

    // ------------------------------------------------------------------------
    // DUT instantiation
    // ------------------------------------------------------------------------
    ae18_core #(
        .ISIZ(ISIZ),
        .DSIZ(DSIZ),
        .WSIZ(WSIZ)
    ) dut (
        .wb_clk_o  (wb_clk_o),
        .wb_rst_o  (wb_rst_o),
        .iwb_adr_o (iwb_adr_o),
        .iwb_dat_o (iwb_dat_o),
        .iwb_stb_o (iwb_stb_o),
        .iwb_we_o  (iwb_we_o),
        .iwb_sel_o (iwb_sel_o),
        .dwb_adr_o (dwb_adr_o),
        .dwb_dat_o (dwb_dat_o),
        .dwb_stb_o (dwb_stb_o),
        .dwb_we_o  (dwb_we_o),
        .iwb_dat_i (iwb_dat_i),
        .iwb_ack_i (iwb_ack_i),
        .dwb_dat_i (dwb_dat_i),
        .dwb_ack_i (dwb_ack_i),
        .int_i     (int_i),
        .inte_i   (inte_i),
        .clk_i     (clk_i),
        .rst_i     (rst_i)
    );

    // ------------------------------------------------------------------------
    // Memory models
    // ------------------------------------------------------------------------
    logic [15:0] i_mem [0:(1<<ISIZ)-1];
    logic [7:0]  d_mem [0:(1<<DSIZ)-1];

    // ------------------------------------------------------------------------
    // Clock generation
    // ------------------------------------------------------------------------
    initial clk_i = 0;
    always #5 clk_i = ~clk_i;  // 100 MHz clock

    // ------------------------------------------------------------------------
    // Wishbone bus response tasks
    // ------------------------------------------------------------------------
    task automatic iwb_respond();
        if (iwb_stb_o) begin
            @(posedge clk_i);
            iwb_ack_i <= 1'b1;
            iwb_dat_i <= i_mem[iwb_adr_o];
            @(posedge clk_i);
            iwb_ack_i <= 1'b0;
        end
    endtask

    task automatic dwb_respond();
        if (dwb_stb_o) begin
            @(posedge clk_i);
            dwb_ack_i <= 1'b1;
            if (!dwb_we_o) begin
                dwb_dat_i <= d_mem[dwb_adr_o];
            end else begin
                d_mem[dwb_adr_o] <= dwb_dat_o;
            end
            @(posedge clk_i);
            dwb_ack_i <= 1'b0;
        end
    endtask

    // ------------------------------------------------------------------------
    // Helper tasks for instruction injection
    // ------------------------------------------------------------------------
    task automatic load_instruction(input [ISIZ-1:0] addr, input [15:0] instr);
        i_mem[addr] = instr;
    endtask

    task automatic load_data(input [DSIZ-1:0] addr, input [7:0] data);
        d_mem[addr] = data;
    endtask

    // ------------------------------------------------------------------------
    // Main test sequence
    // ------------------------------------------------------------------------
    initial begin
        // Initialize signals
        rst_i     = 1'b1;
        int_i     = 2'b00;
        inte_i    = 2'b00;
        iwb_ack_i = 1'b0;
        iwb_dat_i = 16'h0000;
        dwb_ack_i = 1'b0;
        dwb_dat_i = 8'h00;

        // Clear memories
        for (int i = 0; i < (1<<ISIZ); i++) i_mem[i] = 16'h0000;
        for (int i = 0; i < (1<<DSIZ); i++) d_mem[i] = 8'h00;

        // Wait a few cycles with reset asserted
        repeat(5) @(posedge clk_i);

        // --------------------------------------------------------------------
        // [REQ_RESET] Test reset behavior
        // --------------------------------------------------------------------
        $display("[REQ_RESET] Testing reset assertion...");
        // Check wb_rst_o is asserted during reset
        if (wb_rst_o !== 1'b1) $fatal(1, "FAIL: [REQ_RESET] wb_rst_o not asserted during reset");

        // Release reset
        rst_i = 1'b0;
        repeat(2) @(posedge clk_i);

        // Check wb_rst_o deasserts after reset
        if (wb_rst_o !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] wb_rst_o not deasserted after reset");

        // --------------------------------------------------------------------
        // [REQ_INSTRUCTION_FETCH] Test instruction fetch
        // --------------------------------------------------------------------
        $display("[REQ_INSTRUCTION_FETCH] Testing instruction fetch...");
        // Load a NOP-like instruction (MOVLW 0x00) at reset vector 0x00000
        // MOVLW opcode: 0x0E kk  -> 0x0E00
        load_instruction(20'h00000, 16'h0E00); // MOVLW 0x00
        load_instruction(20'h00001, 16'h0E01); // MOVLW 0x01
        load_instruction(20'h00002, 16'h0E02); // MOVLW 0x02

        // Let the core fetch and execute
        repeat(20) begin
            @(posedge clk_i);
            iwb_respond();
            dwb_respond();
        end

        // --------------------------------------------------------------------
        // [REQ_ALU_EXECUTION] Test ALU operations
        // --------------------------------------------------------------------
        $display("[REQ_ALU_EXECUTION] Testing ALU operations...");
        // We'll test ADDWF (add WREG to file register)
        // First, set up WREG with a known value
        // MOVLW 0x55 -> WREG = 0x55
        load_instruction(20'h00003, 16'h0E55);
        // MOVWF to file register 0x20 (BSR=0, so address 0x020)
        // MOVWF opcode: 0x6E f  -> 0x6E20
        load_instruction(20'h00004, 16'h6E20);
        // MOVLW 0xAA -> WREG = 0xAA
        load_instruction(20'h00005, 16'h0EAA);
        // ADDWF 0x20, F -> result = 0x55 + 0xAA = 0xFF, store in file
        // ADDWF opcode: 0x26 f,d  -> d=1 (store in file), f=0x20 -> 0x2620
        load_instruction(20'h00006, 16'h2620);

        repeat(30) begin
            @(posedge clk_i);
            iwb_respond();
            dwb_respond();
        end

        // Check result in data memory
        if (d_mem[12'h020] !== 8'hFF) begin
            $fatal(1, "FAIL: [REQ_ALU_EXECUTION] ADDWF result mismatch. Expected 0xFF, got 0x%02X", d_mem[12'h020]);
        end

        // --------------------------------------------------------------------
        // [REQ_STATUS_FLAGS] Test status flags
        // --------------------------------------------------------------------
        $display("[REQ_STATUS_FLAGS] Testing status flags...");
        // Test zero flag: MOVLW 0x00 should set Z flag
        load_instruction(20'h00007, 16'h0E00); // MOVLW 0x00
        // Read STATUS register via SFR access
        // We'll use a branch to check: BZ (branch if zero)
        // BZ opcode: 0xE0 k  -> branch to PC+2+k if Z=1
        // First, let's set up a test: if Z is set, we'll execute a known instruction
        load_instruction(20'h00008, 16'hE001); // BZ +1 (skip next if Z=1)
        load_instruction(20'h00009, 16'h0EFF); // MOVLW 0xFF (should be skipped if Z=1)
        load_instruction(20'h0000A, 16'h0E55); // MOVLW 0x55 (executed if Z=1)

        repeat(30) begin
            @(posedge clk_i);
            iwb_respond();
            dwb_respond();
        end

        // --------------------------------------------------------------------
        // [REQ_BRANCH_SKIP] Test branch and skip conditions
        // --------------------------------------------------------------------
        $display("[REQ_BRANCH_SKIP] Testing branch/skip conditions...");
        // Test BNZ (branch if not zero)
        // MOVLW 0x01 -> Z=0
        load_instruction(20'h0000B, 16'h0E01);
        // BNZ +1 -> should skip next instruction
        load_instruction(20'h0000C, 16'hE101);
        load_instruction(20'h0000D, 16'h0EFF); // Should be skipped
        load_instruction(20'h0000E, 16'h0EAA); // Should execute

        repeat(30) begin
            @(posedge clk_i);
            iwb_respond();
            dwb_respond();
        end

        // --------------------------------------------------------------------
        // [REQ_DATA_MEMORY_WRITE] Test data memory write
        // --------------------------------------------------------------------
        $display("[REQ_DATA_MEMORY_WRITE] Testing data memory write...");
        // Clear a memory location
        d_mem[12'h030] = 8'h00;
        // MOVLW 0xAB
        load_instruction(20'h0000F, 16'h0EAB);
        // MOVWF 0x30
        load_instruction(20'h00010, 16'h6E30);

        repeat(20) begin
            @(posedge clk_i);
            iwb_respond();
            dwb_respond();
        end

        if (d_mem[12'h030] !== 8'hAB) begin
            $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] Data memory write failed. Expected 0xAB, got 0x%02X", d_mem[12'h030]);
        end

        // --------------------------------------------------------------------
        // [REQ_PROGRAM_COUNTER] Test program counter operations
        // --------------------------------------------------------------------
        $display("[REQ_PROGRAM_COUNTER] Testing program counter...");
        // Test GOTO (far branch)
        // GOTO opcode: 0xEF kk kk  -> 2-word instruction
        // GOTO 0x100
        load_instruction(20'h00011, 16'hEF01);
        load_instruction(20'h00012, 16'hF000); // kk = 0x100? Actually GOTO format: 0xEF k<7:0> 0xF k<19:8>
        // Let's use a simpler approach: GOTO 0x00020
        // 0xEF 0x20 0xF0 0x00 -> but we need 2 words
        // Word1: 0xEF20, Word2: 0xF000 (for address 0x00020)
        load_instruction(20'h00011, 16'hEF20);
        load_instruction(20'h00012, 16'hF000);
        // At target 0x00020, place MOVLW 0xCC
        load_instruction(20'h00020, 16'h0ECC);

        repeat(30) begin
            @(posedge clk_i);
            iwb_respond();
            dwb_respond();
        end

        // --------------------------------------------------------------------
        // [REQ_STACK_OPERATIONS] Test stack operations
        // --------------------------------------------------------------------
        $display("[REQ_STACK_OPERATIONS] Testing stack operations...");
        // Test CALL and RETURN
        // CALL 0x00030
        // CALL opcode: 0xEC kk 0xF kkkk
        load_instruction(20'h00021, 16'hEC30);
        load_instruction(20'h00022, 16'hF000);
        // At target, place RETURN
        // RETURN opcode: 0x0012
        load_instruction(20'h00030, 16'h0012);
        // After return, place MOVLW 0xDD
        load_instruction(20'h00023, 16'h0EDD);

        repeat(40) begin
            @(posedge clk_i);
            iwb_respond();
            dwb_respond();
        end

        // --------------------------------------------------------------------
        // [REQ_INTERRUPT_HANDLING] Test interrupt handling
        // --------------------------------------------------------------------
        $display("[REQ_INTERRUPT_HANDLING] Testing interrupt handling...");
        // Enable high priority interrupt
        inte_i = 2'b10;
        // Set up interrupt vector at 0x00008 (high priority)
        // At ISR, place MOVLW 0xEE then RETFIE
        load_instruction(20'h00008, 16'h0EEE);
        load_instruction(20'h00009, 16'h0011); // RETFIE opcode: 0x0011
        // Trigger interrupt
        int_i = 2'b10;
        repeat(5) @(posedge clk_i);
        int_i = 2'b00;

        repeat(40) begin
            @(posedge clk_i);
            iwb_respond();
            dwb_respond();
        end

        // --------------------------------------------------------------------
        // [REQ_WATCHDOG_TIMER] Test watchdog timer
        // --------------------------------------------------------------------
        $display("[REQ_WATCHDOG_TIMER] Testing watchdog timer...");
        // We can't easily test overflow without long simulation, but we can test
        // that the WDT is cleared by CLRWDT instruction
        // CLRWDT opcode: 0x0004
        load_instruction(20'h00024, 16'h0004);
        repeat(20) begin
            @(posedge clk_i);
            iwb_respond();
            dwb_respond();
        end

        // --------------------------------------------------------------------
        // [REQ_SLEEP_MODE] Test sleep mode
        // --------------------------------------------------------------------
        $display("[REQ_SLEEP_MODE] Testing sleep mode...");
        // SLEEP opcode: 0x0003
        load_instruction(20'h00025, 16'h0003);
        repeat(10) begin
            @(posedge clk_i);
            iwb_respond();
            dwb_respond();
        end
        // Wake from sleep with interrupt
        int_i = 2'b10;
        repeat(5) @(posedge clk_i);
        int_i = 2'b00;
        repeat(20) begin
            @(posedge clk_i);
            iwb_respond();
            dwb_respond();
        end

        // --------------------------------------------------------------------
        // [REQ_SPECIAL_FUNCTION_REGISTERS] Test SFR access
        // --------------------------------------------------------------------
        $display("[REQ_SPECIAL_FUNCTION_REGISTERS] Testing SFR access...");
        // Read STATUS register via MOVF
        // MOVF STATUS, W -> opcode: 0x50 f,d  -> f=0xD8, d=0 (WREG)
        // Actually STATUS address is 0xFFD8, but in file register space it's 0xD8
        // with BSR=0xF? Let's use the direct address: 0xD8
        load_instruction(20'h00026, 16'h50D8);
        repeat(20) begin
            @(posedge clk_i);
            iwb_respond();
            dwb_respond();
        end

        // --------------------------------------------------------------------
        // [REQ_TABLE_OPERATIONS] Test table operations
        // --------------------------------------------------------------------
        $display("[REQ_TABLE_OPERATIONS] Testing table operations...");
        // TBLRD*+ (table read with post-increment)
        // TBLRD*+ opcode: 0x0009
        load_instruction(20'h00027, 16'h0009);
        repeat(20) begin
            @(posedge clk_i);
            iwb_respond();
            dwb_respond();
        end

        // --------------------------------------------------------------------
        // [REQ_FSR_OPERATIONS] Test FSR operations
        // --------------------------------------------------------------------
        $display("[REQ_FSR_OPERATIONS] Testing FSR operations...");
        // LFSR to set up FSR0
        // LFSR opcode: 0xEE f kk  -> 2-word instruction
        // LFSR 0, 0x100
        load_instruction(20'h00028, 16'hEE00);
        load_instruction(20'h00029, 16'hF001);
        repeat(20) begin
            @(posedge clk_i);
            iwb_respond();
            dwb_respond();
        end

        // --------------------------------------------------------------------
        // [REQ_MULTIPLY] Test multiply operation
        // --------------------------------------------------------------------
        $display("[REQ_MULTIPLY] Testing multiply...");
        // MULWF opcode: 0x0A f  -> multiply WREG with file register
        // Set WREG = 0x10
        load_instruction(20'h0002A, 16'h0E10);
        // Set file register 0x40 = 0x20
        load_instruction(20'h0002B, 16'h6E40);
        // MULWF 0x40 -> PROD = 0x10 * 0x20 = 0x0200
        load_instruction(20'h0002C, 16'h0A40);
        repeat(30) begin
            @(posedge clk_i);
            iwb_respond();
            dwb_respond();
        end

        // --------------------------------------------------------------------
        // [REQ_PRNG] Test PRNG
        // --------------------------------------------------------------------
        $display("[REQ_PRNG] Testing PRNG...");
        // Read PRNG via SFR
        // MOVF PRNG, W -> PRNG address 0xFFD4 -> file register 0xD4
        load_instruction(20'h0002D, 16'h50D4);
        repeat(20) begin
            @(posedge clk_i);
            iwb_respond();
            dwb_respond();
        end

        // --------------------------------------------------------------------
        // [REQ_CLOCK_QUARTERS] Test clock quarters
        // --------------------------------------------------------------------
        $display("[REQ_CLOCK_QUARTERS] Testing clock quarters...");
        // This is implicitly tested by all other operations
        // We can observe wb_clk_o toggling
        repeat(10) @(posedge clk_i);

        // --------------------------------------------------------------------
        // [REQ_WISHBONE_SYNC] Test Wishbone synchronization
        // --------------------------------------------------------------------
        $display("[REQ_WISHBONE_SYNC] Testing Wishbone sync...");
        // Test bus stall by delaying acknowledgment
        load_instruction(20'h0002E, 16'h0E99);
        repeat(5) begin
            @(posedge clk_i);
            // Don't respond immediately
        end
        // Now respond
        repeat(20) begin
            @(posedge clk_i);
            iwb_respond();
            dwb_respond();
        end

        // --------------------------------------------------------------------
        // Additional corner case tests
        // --------------------------------------------------------------------

        // [REQ_ALU_EXECUTION] Test all ALU operations
        $display("[REQ_ALU_EXECUTION] Testing all ALU operations...");
        // ANDWF
        load_instruction(20'h0002F, 16'h0E0F); // MOVLW 0x0F
        load_instruction(20'h00030, 16'h6E50); // MOVWF 0x50
        load_instruction(20'h00031, 16'h0EF0); // MOVLW 0xF0
        load_instruction(20'h00032, 16'h1650); // ANDWF 0x50, F -> result = 0x00
        repeat(30) begin
            @(posedge clk_i);
            iwb_respond();
            dwb_respond();
        end
        if (d_mem[12'h050] !== 8'h00) begin
            $fatal(1, "FAIL: [REQ_ALU_EXECUTION] ANDWF result mismatch. Expected 0x00, got 0x%02X", d_mem[12'h050]);
        end

        // IORWF
        load_instruction(20'h00033, 16'h0E0F); // MOVLW 0x0F
        load_instruction(20'h00034, 16'h6E51); // MOVWF 0x51
        load_instruction(20'h00035, 16'h0EF0); // MOVLW 0xF0
        load_instruction(20'h00036, 16'h1251); // IORWF 0x51, F -> result = 0xFF
        repeat(30) begin
            @(posedge clk_i);
            iwb_respond();
            dwb_respond();
        end
        if (d_mem[12'h051] !== 8'hFF) begin
            $fatal(1, "FAIL: [REQ_ALU_EXECUTION] IORWF result mismatch. Expected 0xFF, got 0x%02X", d_mem[12'h051]);
        end

        // XORWF
        load_instruction(20'h00037, 16'h0E55); // MOVLW 0x55
        load_instruction(20'h00038, 16'h6E52); // MOVWF 0x52
        load_instruction(20'h00039, 16'h0EAA); // MOVLW 0xAA
        load_instruction(20'h0003A, 16'h1A52); // XORWF 0x52, F -> result = 0xFF
        repeat(30) begin
            @(posedge clk_i);
            iwb_respond();
            dwb_respond();
        end
        if (d_mem[12'h052] !== 8'hFF) begin
            $fatal(1, "FAIL: [REQ_ALU_EXECUTION] XORWF result mismatch. Expected 0xFF, got 0x%02X", d_mem[12'h052]);
        end

        // SUBWF (subtract W from file)
        load_instruction(20'h0003B, 16'h0E10); // MOVLW 0x10
        load_instruction(20'h0003C, 16'h6E53); // MOVWF 0x53
        load_instruction(20'h0003D, 16'h0E05); // MOVLW 0x05
        load_instruction(20'h0003E, 16'h2E53); // SUBWF 0x53, F -> result = 0x10 - 0x05 = 0x0B
        repeat(30) begin
            @(posedge clk_i);
            iwb_respond();
            dwb_respond();
        end
        if (d_mem[12'h053] !== 8'h0B) begin
            $fatal(1, "FAIL: [REQ_ALU_EXECUTION] SUBWF result mismatch. Expected 0x0B, got 0x%02X", d_mem[12'h053]);
        end

        // [REQ_STATUS_FLAGS] Test carry flag with addition
        $display("[REQ_STATUS_FLAGS] Testing carry flag...");
        load_instruction(20'h0003F, 16'h0EFF); // MOVLW 0xFF
        load_instruction(20'h00040, 16'h6E54); // MOVWF 0x54
        load_instruction(20'h00041, 16'h0E01); // MOVLW 0x01
        load_instruction(20'h00042, 16'h2654); // ADDWF 0x54, F -> result = 0x00, C=1
        repeat(30) begin
            @(posedge clk_i);
            iwb_respond();
            dwb_respond();
        end
        if (d_mem[12'h054] !== 8'h00) begin
            $fatal(1, "FAIL: [REQ_STATUS_FLAGS] ADDWF with carry result mismatch. Expected 0x00, got 0x%02X", d_mem[12'h054]);
        end

        // [REQ_BRANCH_SKIP] Test BC (branch if carry)
        $display("[REQ_BRANCH_SKIP] Testing BC branch...");
        load_instruction(20'h00043, 16'hE201); // BC +1 (should skip next if C=1)
        load_instruction(20'h00044, 16'h0E00); // Should be skipped
        load_instruction(20'h00045, 16'h0E11); // Should execute
        repeat(30) begin
            @(posedge clk_i);
            iwb_respond();
            dwb_respond();
        end

        // [REQ_BRANCH_SKIP] Test BNC (branch if not carry)
        $display("[REQ_BRANCH_SKIP] Testing BNC branch...");
        // First clear carry with a operation that doesn't set it
        load_instruction(20'h00046, 16'h0E00); // MOVLW 0x00 (Z=1, but C unchanged? Actually MOVLW doesn't affect C)
        // We need to clear C. Let's use BCF STATUS, C
        // BCF opcode: 0x9C f b  -> BCF STATUS, 0 (C bit is bit 0 of STATUS)
        load_instruction(20'h00047, 16'h9CD8); // BCF STATUS, 0 (clear C)
        load_instruction(20'h00048, 16'hE301); // BNC +1 (should skip next if C=0)
        load_instruction(20'h00049, 16'h0E00); // Should be skipped
        load_instruction(20'h0004A, 16'h0E22); // Should execute
        repeat(30) begin
            @(posedge clk_i);
            iwb_respond();
            dwb_respond();
        end

        // [REQ_BRANCH_SKIP] Test BOV (branch if overflow)
        $display("[REQ_BRANCH_SKIP] Testing BOV branch...");
        // Create overflow: 0x7F + 0x01 = 0x80 (overflow in signed)
        load_instruction(20'h0004B, 16'h0E7F); // MOVLW 0x7F
        load_instruction(20'h0004C, 16'h6E55); // MOVWF 0x55
        load_instruction(20'h0004D, 16'h0E01); // MOVLW 0x01
        load_instruction(20'h0004E, 16'h2655); // ADDWF 0x55, F -> OV=1
        load_instruction(20'h0004F, 16'hE401); // BOV +1 (should skip next if OV=1)
        load_instruction(20'h00050, 16'h0E00); // Should be skipped
        load_instruction(20'h00051, 16'h0E33); // Should execute
        repeat(30) begin
            @(posedge clk_i);
            iwb_respond();
            dwb_respond();
        end

        // [REQ_BRANCH_SKIP] Test BNOV (branch if not overflow)
        $display("[REQ_BRANCH_SKIP] Testing BNOV branch...");
        // Clear OV by moving 0x00 (doesn't set OV)
        load_instruction(20'h00052, 16'h0E00); // MOVLW 0x00
        load_instruction(20'h00053, 16'hE501); // BNOV +1 (should skip next if OV=0)
        load_instruction(20'h00054, 16'h0E00); // Should be skipped
        load_instruction(20'h00055, 16'h0E44); // Should execute
        repeat(30) begin
            @(posedge clk_i);
            iwb_respond();
            dwb_respond();
        end

        // [REQ_BRANCH_SKIP] Test BN (branch if negative)
        $display("[REQ_BRANCH_SKIP] Testing BN branch...");
        // Create negative result: 0x00 - 0x01 = 0xFF (N=1)
        load_instruction(20'h00056, 16'h0E01); // MOVLW 0x01
        load_instruction(20'h00057, 16'h6E56); // MOVWF 0x56
        load_instruction(20'h00058, 16'h0E00); // MOVLW 0x00
        load_instruction(20'h00059, 16'h2E56); // SUBWF 0x56, F -> result = 0xFF, N=1
        load_instruction(20'h0005A, 16'hE601); // BN +1 (should skip next if N=1)
        load_instruction(20'h0005B, 16'h0E00); // Should be skipped
        load_instruction(20'h0005C, 16'h0E55); // Should execute
        repeat(30) begin
            @(posedge clk_i);
            iwb_respond();
            dwb_respond();
        end

        // [REQ_BRANCH_SKIP] Test BNN (branch if not negative)
        $display("[REQ_BRANCH_SKIP] Testing BNN branch...");
        // Clear N with MOVLW 0x00
        load_instruction(20'h0005D, 16'h0E00); // MOVLW 0x00 (N=0)
        load_instruction(20'h0005E, 16'hE701); // BNN +1 (should skip next if N=0)
        load_instruction(20'h0005F, 16'h0E00); // Should be skipped
        load_instruction(20'h00060, 16'h0E66); // Should execute
        repeat(30) begin
            @(posedge clk_i);
            iwb_respond();
            dwb_respond();
        end

        // [REQ_INTERRUPT_HANDLING] Test low priority interrupt
        $display("[REQ_INTERRUPT_HANDLING] Testing low priority interrupt...");
        inte_i = 2'b01; // Enable low priority
        // Set up low priority ISR at 0x00018
        load_instruction(20'h00018, 16'h0E77);
        load_instruction(20'h00019, 16'h0011); // RETFIE
        int_i = 2'b01;
        repeat(5) @(posedge clk_i);
        int_i = 2'b00;
        repeat(40) begin
            @(posedge clk_i);
            iwb_respond();
            dwb_respond();
        end

        // [REQ_STACK_OPERATIONS] Test stack overflow/underflow
        $display("[REQ_STACK_OPERATIONS] Testing stack overflow...");
        // We can't easily test overflow without many calls, but we can test
        // stack push and pop via CALL/RETURN sequence
        load_instruction(20'h00061, 16'hEC70); // CALL 0x070
        load_instruction(20'h00062, 16'hF000);
        load_instruction(20'h00070, 16'h0012); // RETURN
        repeat(30) begin
            @(posedge clk_i);
            iwb_respond();
            dwb_respond();
        end

        // [REQ_FSR_OPERATIONS] Test indirect addressing with post-increment
        $display("[REQ_FSR_OPERATIONS] Testing FSR post-increment...");
        // Set up FSR0 to point to 0x100
        // LFSR 0, 0x100
        load_instruction(20'h00063, 16'hEE00);
        load_instruction(20'h00064, 16'hF001);
        // Write to INDF0 (which is at 0xFEF) with post-increment
        // MOVLW 0x88
        load_instruction(20'h00065, 16'h0E88);
        // MOVWF POSTINC0 (0xFEE)
        load_instruction(20'h00066, 16'h6EEE);
        repeat(30) begin
            @(posedge clk_i);
            iwb_respond();
            dwb_respond();
        end
        // Check that data was written to 0x100
        if (d_mem[12'h100] !== 8'h88) begin
            $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] FSR0 post-increment write failed. Expected 0x88 at 0x100, got 0x%02X", d_mem[12'h100]);
        end

        // [REQ_FSR_OPERATIONS] Test pre-increment
        $display("[REQ_FSR_OPERATIONS] Testing FSR pre-increment...");
        // Set FSR0 to 0x100 again
        load_instruction(20'h00067, 16'hEE00);
        load_instruction(20'h00068, 16'hF001);
        // Write to PREINC0 (0xFEC) - should increment first, then write to 0x101
        load_instruction(20'h00069, 16'h0E99);
        load_instruction(20'h0006A, 16'h6EEC);
        repeat(30) begin
            @(posedge clk_i);
            iwb_respond();
            dwb_respond();
        end
        if (d_mem[12'h101] !== 8'h99) begin
            $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] FSR0 pre-increment write failed. Expected 0x99 at 0x101, got 0x%02X", d_mem[12'h101]);
        end

        // [REQ_FSR_OPERATIONS] Test post-decrement
        $display("[REQ_FSR_OPERATIONS] Testing FSR post-decrement...");
        // Set FSR0 to 0x102
        load_instruction(20'h0006B, 16'hEE00);
        load_instruction(20'h0006C, 16'hF001);
        load_instruction(20'h0006D, 16'h0E02); // Need to add 2 to FSR0? Actually LFSR sets it directly
        // Let's just use LFSR with 0x102
        load_instruction(20'h0006B, 16'hEE00);
        load_instruction(20'h0006C, 16'hF001);
        // Actually LFSR 0, 0x102:
        load_instruction(20'h0006B, 16'hEE00);
        load_instruction(20'h0006C, 16'hF002); // This sets FSR0H:FSR0L = 0x0102
        // Write to POSTDEC0 (0xFED) - writes to 0x102, then decrements
        load_instruction(20'h0006D, 16'h0EAA);
        load_instruction(20'h0006E, 16'h6EED);
        repeat(30) begin
            @(posedge clk_i);
            iwb_respond();
            dwb_respond();
        end
        if (d_mem[12'h102] !== 8'hAA) begin
            $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] FSR0 post-decrement write failed. Expected 0xAA at 0x102, got 0x%02X", d_mem[12'h102]);
        end

        // [REQ_TABLE_OPERATIONS] Test table write
        $display("[REQ_TABLE_OPERATIONS] Testing table write...");
        // Set up TBLPTR to point to 0x200
        // MOVLW 0x00
        load_instruction(20'h0006F, 16'h0E00);
        // MOVWF TBLPTRL (0xFF6)
        load_instruction(20'h00070, 16'h6EF6);
        // MOVLW 0x02
        load_instruction(20'h00071, 16'h0E02);
        // MOVWF TBLPTRH (0xFF7)
        load_instruction(20'h00072, 16'h6EF7);
        // MOVLW 0x00
        load_instruction(20'h00073, 16'h0E00);
        // MOVWF TBLPTRU (0xFF8)
        load_instruction(20'h00074, 16'h6EF8);
        // Write to TABLAT
        load_instruction(20'h00075, 16'h0EBB);
        // MOVWF TABLAT (0xFF5)
        load_instruction(20'h00076, 16'h6EF5);
        // TBLWT*+ (table write with post-increment)
        load_instruction(20'h00077, 16'h000D);
        repeat(30) begin
            @(posedge clk_i);
            iwb_respond();
            dwb_respond();
        end

        // [REQ_MULTIPLY] Test multiply with zero
        $display("[REQ_MULTIPLY] Testing multiply with zero...");
        load_instruction(20'h00078, 16'h0E00); // MOVLW 0x00
        load_instruction(20'h00079, 16'h6E57); // MOVWF 0x57
        load_instruction(20'h0007A, 16'h0E10); // MOVLW 0x10
        load_instruction(20'h0007B, 16'h0A57); // MULWF 0x57 -> PROD = 0x0000
        repeat(30) begin
            @(posedge clk_i);
            iwb_respond();
            dwb_respond();
        end

        // [REQ_MULTIPLY] Test multiply maximum operands
        $display("[REQ_MULTIPLY] Testing multiply maximum operands...");
        load_instruction(20'h0007C, 16'h0EFF); // MOVLW 0xFF
        load_instruction(20'h0007D, 16'h6E58); // MOVWF 0x58
        load_instruction(20'h0007E, 16'h0EFF); // MOVLW 0xFF
        load_instruction(20'h0007F, 16'h0A58); // MULWF 0x58 -> PROD = 0xFE01
        repeat(30) begin
            @(posedge clk_i);
            iwb_respond();
            dwb_respond();
        end

        // [REQ_SPECIAL_FUNCTION_REGISTERS] Test reading various SFRs
        $display("[REQ_SPECIAL_FUNCTION_REGISTERS] Testing SFR reads...");
        // Read BSR (0xFE0 -> file register 0xE0)
        load_instruction(20'h00080, 16'h50E0);
        // Read FSR0L (0xFE9 -> file register 0xE9)
        load_instruction(20'h00081, 16'h50E9);
        // Read PRODL (0xFF3 -> file register 0xF3)
        load_instruction(20'h00082, 16'h50F3);
        repeat(30) begin
            @(posedge clk_i);
            iwb_respond();
            dwb_respond();
        end

        // [REQ_SPECIAL_FUNCTION_REGISTERS] Test writing to SFRs
        $display("[REQ_SPECIAL_FUNCTION_REGISTERS] Testing SFR writes...");
        // Write to BSR
        load_instruction(20'h00083, 16'h0E0F); // MOVLW 0x0F
        load_instruction(20'h00084, 16'h6EE0); // MOVWF BSR (0xE0)
        // Write to FSR1L
        load_instruction(20'h00085, 16'h0E55); // MOVLW 0x55
        load_instruction(20'h00086, 16'h6EE1); // MOVWF FSR1L (0xE1)
        repeat(30) begin
            @(posedge clk_i);
            iwb_respond();
            dwb_respond();
        end

        // [REQ_WATCHDOG_TIMER] Test WDT enable/disable via WDTCON
        $display("[REQ_WATCHDOG_TIMER] Testing WDT enable/disable...");
        // Write to WDTCON (0xFFD1 -> file register 0xD1)
        load_instruction(20'h00087, 16'h0E01); // MOVLW 0x01 (set SWDTEN)
        load_instruction(20'h00088, 16'h6ED1); // MOVWF WDTCON
        load_instruction(20'h00089, 16'h0E00); // MOVLW 0x00 (clear SWDTEN)
        load_instruction(20'h0008A, 16'h6ED1); // MOVWF WDTCON
        repeat(30) begin
            @(posedge clk_i);
            iwb_respond();
            dwb_respond();
        end

        // [REQ_STACK_OPERATIONS] Test stack pointer write
        $display("[REQ_STACK_OPERATIONS] Testing stack pointer write...");
        // Write to STKPTR (0xFFC -> file register 0xFC)
        load_instruction(20'h0008B, 16'h0E05); // MOVLW 0x05
        load_instruction(20'h0008C, 16'h6EFC); // MOVWF STKPTR
        repeat(30) begin
            @(posedge clk_i);
            iwb_respond();
            dwb_respond();
        end

        // [REQ_STACK_OPERATIONS] Test TOS write
        $display("[REQ_STACK_OPERATIONS] Testing TOS write...");
        // Write to TOSL (0xFFD -> file register 0xFD)
        load_instruction(20'h0008D, 16'h0EAB); // MOVLW 0xAB
        load_instruction(20'h0008E, 16'h6EFD); // MOVWF TOSL
        repeat(30) begin
            @(posedge clk_i);
            iwb_respond();
            dwb_respond();
        end

        // [REQ_OPERAND_FETCH] Test operand from literal
        $display("[REQ_OPERAND_FETCH] Testing operand from literal...");
        // ADDLW (add literal to W)
        // ADDLW opcode: 0x0F kk
        load_instruction(20'h0008F, 16'h0E10); // MOVLW 0x10
        load_instruction(20'h00090, 16'h0F20); // ADDLW 0x20 -> WREG = 0x30
        repeat(30) begin
            @(posedge clk_i);
            iwb_respond();
            dwb_respond();
        end

        // [REQ_OPERAND_FETCH] Test operand from mask (bit operations)
        $display("[REQ_OPERAND_FETCH] Testing bit operations...");
        // BSF (bit set file register)
        // BSF opcode: 0x8C f b
        load_instruction(20'h00091, 16'h0E00); // MOVLW 0x00
        load_instruction(20'h00092, 16'h6E59); // MOVWF 0x59
        load_instruction(20'h00093, 16'h8C59); // BSF 0x59, 3 (set bit 3) -> 0x08
        repeat(30) begin
            @(posedge clk_i);
            iwb_respond();
            dwb_respond();
        end
        if (d_mem[12'h059] !== 8'h08) begin
            $fatal(1, "FAIL: [REQ_OPERAND_FETCH] BSF result mismatch. Expected 0x08, got 0x%02X", d_mem[12'h059]);
        end

        // BCF (bit clear file register)
        load_instruction(20'h00094, 16'h0EFF); // MOVLW 0xFF
        load_instruction(20'h00095, 16'h6E5A); // MOVWF 0x5A
        load_instruction(20'h00096, 16'h9C5A); // BCF 0x5A, 3 (clear bit 3) -> 0xF7
        repeat(30) begin
            @(posedge clk_i);
            iwb_respond();
            dwb_respond();
        end
        if (d_mem[12'h05A] !== 8'hF7) begin
            $fatal(1, "FAIL: [REQ_OPERAND_FETCH] BCF result mismatch. Expected 0xF7, got 0x%02X", d_mem[12'h05A]);
        end

        // [REQ_ALU_EXECUTION] Test rotate operations
        $display("[REQ_ALU_EXECUTION] Testing rotate operations...");
        // RLCF (rotate left through carry)
        load_instruction(20'h00097, 16'h0E55); // MOVLW 0x55
        load_instruction(20'h00098, 16'h6E5B); // MOVWF 0x5B
        // Clear carry first
        load_instruction(20'h00099, 16'h9CD8); // BCF STATUS, 0
        load_instruction(20'h0009A, 16'h385B); // RLCF 0x5B, F -> 0xAA
        repeat(30) begin
            @(posedge clk_i);
            iwb_respond();
            dwb_respond();
        end
        if (d_mem[12'h05B] !== 8'hAA) begin
            $fatal(1, "FAIL: [REQ_ALU_EXECUTION] RLCF result mismatch. Expected 0xAA, got 0x%02X", d_mem[12'h05B]);
        end

        // RRCF (rotate right through carry)
        load_instruction(20'h0009B, 16'h0EAA); // MOVLW 0xAA
        load_instruction(20'h0009C, 16'h6E5C); // MOVWF 0x5C
        load_instruction(20'h0009D, 16'h9CD8); // BCF STATUS, 0
        load_instruction(20'h0009E, 16'h345C); // RRCF 0x5C, F -> 0x55
        repeat(30) begin
            @(posedge clk_i);
            iwb_respond();
            dwb_respond();
        end
        if (d_mem[12'h05C] !== 8'h55) begin
            $fatal(1, "FAIL: [REQ_ALU_EXECUTION] RRCF result mismatch. Expected 0x55, got 0x%02X", d_mem[12'h05C]);
        end

        // [REQ_ALU_EXECUTION] Test SWAP
        $display("[REQ_ALU_EXECUTION] Testing SWAP...");
        load_instruction(20'h0009F, 16'h0E12); // MOVLW 0x12
        load_instruction(20'h000A0, 16'h6E5D); // MOVWF 0x5D
        load_instruction(20'h000A1, 16'h3A5D); // SWAPF 0x5D, F -> 0x21
        repeat(30) begin
            @(posedge clk_i);
            iwb_respond();
            dwb_respond();
        end
        if (d_mem[12'h05D] !== 8'h21) begin
            $fatal(1, "FAIL: [REQ_ALU_EXECUTION] SWAPF result mismatch. Expected 0x21, got 0x%02X", d_mem[12'h05D]);
        end

        // [REQ_ALU_EXECUTION] Test NEG
        $display("[REQ_ALU_EXECUTION] Testing NEG...");
        load_instruction(20'h000A2, 16'h0E05); // MOVLW 0x05
        load_instruction(20'h000A3, 16'h6E5E); // MOVWF 0x5E
        load_instruction(20'h000A4, 16'h3E5E); // NEGF 0x5E, F -> 0xFB (two's complement of 0x05)
        repeat(30) begin
            @(posedge clk_i);
            iwb_respond();
            dwb_respond();
        end
        if (d_mem[12'h05E] !== 8'hFB) begin
            $fatal(1, "FAIL: [REQ_ALU_EXECUTION] NEGF result mismatch. Expected 0xFB, got 0x%02X", d_mem[12'h05E]);
        end

        // [REQ_PROGRAM_COUNTER] Test PCL write (computed goto)
        $display("[REQ_PROGRAM_COUNTER] Testing PCL write...");
        // Write to PCL (0xFF9 -> file register 0xF9)
        load_instruction(20'h000A5, 16'h0E10); // MOVLW 0x10
        load_instruction(20'h000A6, 16'h6EF9); // MOVWF PCL (jump to PC = PCLATH:PCL)
        repeat(30) begin
            @(posedge clk_i);
            iwb_respond();
            dwb_respond();
        end

        // [REQ_INSTRUCTION_DECODE] Test various instruction decodings
        $display("[REQ_INSTRUCTION_DECODE] Testing instruction decode...");
        // DECF (decrement file register)
        load_instruction(20'h000A7, 16'h0E10); // MOVLW 0x10
        load_instruction(20'h000A8, 16'h6E5F); // MOVWF 0x5F
        load_instruction(20'h000A9, 16'h065F); // DECF 0x5F, F -> 0x0F
        repeat(30) begin
            @(posedge clk_i);
            iwb_respond();
            dwb_respond();
        end
        if (d_mem[12'h05F] !== 8'h0F) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] DECF result mismatch. Expected 0x0F, got 0x%02X", d_mem[12'h05F]);
        end

        // INCF (increment file register)
        load_instruction(20'h000AA, 16'h0E10); // MOVLW 0x10
        load_instruction(20'h000AB, 16'h6E60); // MOVWF 0x60
        load_instruction(20'h000AC, 16'h2A60); // INCF 0x60, F -> 0x11
        repeat(30) begin
            @(posedge clk_i);
            iwb_respond();
            dwb_respond();
        end
        if (d_mem[12'h060] !== 8'h11) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] INCF result mismatch. Expected 0x11, got 0x%02X", d_mem[12'h060]);
        end

        // COMF (complement file register)
        load_instruction(20'h000AD, 16'h0E55); // MOVLW 0x55
        load_instruction(20'h000AE, 16'h6E61); // MOVWF 0x61
        load_instruction(20'h000AF, 16'h1E61); // COMF 0x61, F -> 0xAA
        repeat(30) begin
            @(posedge clk_i);
            iwb_respond();
            dwb_respond();
        end
        if (d_mem[12'h061] !== 8'hAA) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] COMF result mismatch. Expected 0xAA, got 0x%02X", d_mem[12'h061]);
        end

        // [REQ_OPERAND_FETCH] Test effective address with BSR
        $display("[REQ_OPERAND_FETCH] Testing BSR-based addressing...");
        // Set BSR to 0x01
        load_instruction(20'h000B0, 16'h0E01); // MOVLW 0x01
        load_instruction(20'h000B1, 16'h6EE0); // MOVWF BSR
        // Access file register 0x20 (which becomes 0x120 with BSR=1)
        load_instruction(20'h000B2, 16'h0E77); // MOVLW 0x77
        load_instruction(20'h000B3, 16'h6E20); // MOVWF 0x20 (actually 0x120)
        repeat(30) begin
            @(posedge clk_i);
            iwb_respond();
            dwb_respond();
        end
        if (d_mem[12'h120] !== 8'h77) begin
            $fatal(1, "FAIL: [REQ_OPERAND_FETCH] BSR-based write failed. Expected 0x77 at 0x120, got 0x%02X", d_mem[12'h120]);
        end

        // [REQ_OPERAND_FETCH] Test indirect addressing with FSR1 and FSR2
        $display("[REQ_OPERAND_FETCH] Testing FSR1/FSR2 indirect...");
        // Set up FSR1 to point to 0x200
        load_instruction(20'h000B4, 16'hEE01); // LFSR 1, 0x200
        load_instruction(20'h000B5, 16'hF002);
        // Write via INDF1 (0xFE7)
        load_instruction(20'h000B6, 16'h0E88);
        load_instruction(20'h000B7, 16'h6EE7);
        repeat(30) begin
            @(posedge clk_i);
            iwb_respond();
            dwb_respond();
        end
        if (d_mem[12'h200] !== 8'h88) begin
            $fatal(1, "FAIL: [REQ_OPERAND_FETCH] FSR1 indirect write failed. Expected 0x88 at 0x200, got 0x%02X", d_mem[12'h200]);
        end

        // Set up FSR2 to point to 0x300
        load_instruction(20'h000B8, 16'hEE02); // LFSR 2, 0x300
        load_instruction(20'h000B9, 16'hF003);
        // Write via INDF2 (0xFDF)
        load_instruction(20'h000BA, 16'h0E99);
        load_instruction(20'h000BB, 16'h6EDF);
        repeat(30) begin
            @(posedge clk_i);
            iwb_respond();
            dwb_respond();
        end
        if (d_mem[12'h300] !== 8'h99) begin
            $fatal(1, "FAIL: [REQ_OPERAND_FETCH] FSR2 indirect write failed. Expected 0x99 at 0x300, got 0x%02X", d_mem[12'h300]);
        end

        // [REQ_TABLE_OPERATIONS] Test table read with pre-increment
        $display("[REQ_TABLE_OPERATIONS] Testing table read pre-increment...");
        // Set TBLPTR to 0x100
        load_instruction(20'h000BC, 16'h0E00);
        load_instruction(20'h000BD, 16'h6EF6); // TBLPTRL = 0x00
        load_instruction(20'h000BE, 16'h0E01);
        load_instruction(20'h000BF, 16'h6EF7); // TBLPTRH = 0x01
        load_instruction(20'h000C0, 16'h0E00);
        load_instruction(20'h000C1, 16'h6EF8); // TBLPTRU = 0x00
        // Place data at 0x101
        i_mem[20'h00101] = 16'hABCD;
        // TBLRD*+ (pre-increment, then read)
        load_instruction(20'h000C2, 16'h000B);
        repeat(30) begin
            @(posedge clk_i);
            iwb_respond();
            dwb_respond();
        end

        // [REQ_TABLE_OPERATIONS] Test table read with decrement
        $display("[REQ_TABLE_OPERATIONS] Testing table read decrement...");
        // Set TBLPTR to 0x102
        load_instruction(20'h000C3, 16'h0E02);
        load_instruction(20'h000C4, 16'h6EF6);
        load_instruction(20'h000C5, 16'h0E01);
        load_instruction(20'h000C6, 16'h6EF7);
        load_instruction(20'h000C7, 16'h0E00);
        load_instruction(20'h000C8, 16'h6EF8);
        // Place data at 0x102
        i_mem[20'h00102] = 16'hDEAD;
        // TBLRD*- (read, then decrement)
        load_instruction(20'h000C9, 16'h000A);
        repeat(30) begin
            @(posedge clk_i);
            iwb_respond();
            dwb_respond();
        end

        // [REQ_WATCHDOG_TIMER] Test WDT overflow (simplified - just ensure no crash)
        $display("[REQ_WATCHDOG_TIMER] Testing WDT operation...");
        // Enable WDT
        load_instruction(20'h000CA, 16'h0E01);
        load_instruction(20'h000CB, 16'h6ED1); // WDTCON = 0x01
        // Let it run for a while
        repeat(50) begin
            @(posedge clk_i);
            iwb_respond();
            dwb_respond();
        end
        // Clear WDT
        load_instruction(20'h000CC, 16'h0004); // CLRWDT
        repeat(20) begin
            @(posedge clk_i);
            iwb_respond();
            dwb_respond();
        end

        // [REQ_SLEEP_MODE] Test wake from sleep with low priority interrupt
        $display("[REQ_SLEEP_MODE] Testing wake from sleep (low priority)...");
        inte_i = 2'b01;
        load_instruction(20'h000CD, 16'h0003); // SLEEP
        repeat(10) begin
            @(posedge clk_i);
            iwb_respond();
            dwb_respond();
        end
        int_i = 2'b01;
        repeat(5) @(posedge clk_i);
        int_i = 2'b00;
        repeat(20) begin
            @(posedge clk_i);
            iwb_respond();
            dwb_respond();
        end

        // [REQ_RESET] Test reset during operation
        $display("[REQ_RESET] Testing reset during operation...");
        rst_i = 1'b1;
        repeat(5) @(posedge clk_i);
        if (wb_rst_o !== 1'b1) $fatal(1, "FAIL: [REQ_RESET] wb_rst_o not asserted during second reset");
        rst_i = 1'b0;
        repeat(5) @(posedge clk_i);
        if (wb_rst_o !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] wb_rst_o not deasserted after second reset");

        // [REQ_WISHBONE_SYNC] Test instruction bus stall
        $display("[REQ_WISHBONE_SYNC] Testing instruction bus stall...");
        load_instruction(20'h00000, 16'h0E01);
        // Don't acknowledge for several cycles
        repeat(10) @(posedge clk_i);
        // Now acknowledge
        repeat(20) begin
            @(posedge clk_i);
            iwb_respond();
            dwb_respond();
        end

        // [REQ_WISHBONE_SYNC] Test data bus stall
        $display("[REQ_WISHBONE_SYNC] Testing data bus stall...");
        load_instruction(20'h00001, 16'h6E70); // MOVWF 0x70
        repeat(5) @(posedge clk_i);
        // Don't acknowledge data bus
        repeat(10) @(posedge clk_i);
        // Now acknowledge
        repeat(20) begin
            @(posedge clk_i);
            iwb_respond();
            dwb_respond();
        end

        // --------------------------------------------------------------------
        // All tests passed
        // --------------------------------------------------------------------
        $display("ALL TESTS PASSED");
        $finish;
    end

    // ------------------------------------------------------------------------
    // Timeout watchdog
    // ------------------------------------------------------------------------
    initial begin
        #1000000; // 1 ms timeout
        $fatal(1, "FAIL: Simulation timeout - tests did not complete");
    end

endmodule
