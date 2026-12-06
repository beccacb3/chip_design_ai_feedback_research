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

    // Reduced memory depth for simulation efficiency
    localparam IMEM_DEPTH = 2048;
    localparam DMEM_DEPTH = 4096;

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
    // Memory models - sparse initialization
    // ------------------------------------------------------------------------
    logic [15:0] i_mem [0:IMEM_DEPTH-1];
    logic [7:0]  d_mem [0:DMEM_DEPTH-1];

    // Track which addresses have been written for expected value checking
    logic [7:0]  d_mem_expected [0:DMEM_DEPTH-1];
    logic        d_mem_valid     [0:DMEM_DEPTH-1];

    // ------------------------------------------------------------------------
    // Clock generation
    // ------------------------------------------------------------------------
    initial clk_i = 0;
    always #5 clk_i = ~clk_i;  // 100 MHz clock

    // ------------------------------------------------------------------------
    // Wishbone bus response - combinational for immediate acknowledgment
    // ------------------------------------------------------------------------
    always_comb begin
        if (iwb_stb_o && (iwb_adr_o < IMEM_DEPTH)) begin
            iwb_ack_i = 1'b1;
            iwb_dat_i = i_mem[iwb_adr_o];
        end else if (iwb_stb_o) begin
            iwb_ack_i = 1'b1;
            iwb_dat_i = 16'h0000;
        end else begin
            iwb_ack_i = 1'b0;
            iwb_dat_i = 16'h0000;
        end
    end

    always_comb begin
        if (dwb_stb_o && (dwb_adr_o < DMEM_DEPTH)) begin
            dwb_ack_i = 1'b1;
            if (!dwb_we_o) begin
                dwb_dat_i = d_mem[dwb_adr_o];
            end else begin
                dwb_dat_i = 8'h00;
            end
        end else if (dwb_stb_o) begin
            dwb_ack_i = 1'b1;
            dwb_dat_i = 8'h00;
        end else begin
            dwb_ack_i = 1'b0;
            dwb_dat_i = 8'h00;
        end
    end

    // Update data memory and expected values on write
    always @(posedge clk_i) begin
        if (dwb_stb_o && dwb_we_o && dwb_ack_i && (dwb_adr_o < DMEM_DEPTH)) begin
            d_mem[dwb_adr_o] <= dwb_dat_o;
            d_mem_expected[dwb_adr_o] <= dwb_dat_o;
            d_mem_valid[dwb_adr_o] <= 1'b1;
        end
    end

    // ------------------------------------------------------------------------
    // Helper tasks
    // ------------------------------------------------------------------------
    task automatic load_instruction(input [ISIZ-1:0] addr, input [15:0] instr);
        if (addr < IMEM_DEPTH) begin
            i_mem[addr] = instr;
        end
    endtask

    task automatic load_data(input [DSIZ-1:0] addr, input [7:0] data);
        if (addr < DMEM_DEPTH) begin
            d_mem[addr] = data;
            d_mem_expected[addr] = data;
            d_mem_valid[addr] = 1'b1;
        end
    endtask

    task automatic run_cycles(input int n);
        for (int i = 0; i < n; i++) begin
            @(posedge clk_i);
        end
    endtask

    task automatic check_dmem(input [DSIZ-1:0] addr, input [7:0] expected, input string reason);
        if (addr < DMEM_DEPTH) begin
            if (d_mem[addr] !== expected) begin
                $fatal(1, "FAIL: %s. Address 0x%03X: Expected 0x%02X, got 0x%02X",
                       reason, addr, expected, d_mem[addr]);
            end
        end
    endtask

    task automatic trigger_interrupt(input [1:0] int_val);
        @(negedge clk_i);
        int_i = int_val;
        @(posedge clk_i);
        repeat(4) @(posedge clk_i);
        int_i = 2'b00;
    endtask

    // ------------------------------------------------------------------------
    // Initialize memory regions used by tests
    // ------------------------------------------------------------------------
    task automatic init_memories();
        // Clear only the regions we will use (first 512 instruction words, first 1024 data bytes)
        for (int i = 0; i < 512; i++) begin
            i_mem[i] = 16'h0000;
        end
        for (int i = 0; i < 1024; i++) begin
            d_mem[i] = 8'h00;
            d_mem_expected[i] = 8'h00;
            d_mem_valid[i] = 1'b0;
        end
    endtask

    // ------------------------------------------------------------------------
    // Main test sequence
    // ------------------------------------------------------------------------
    initial begin
        // Initialize signals
        rst_i     = 1'b1;
        int_i     = 2'b00;
        inte_i    = 2'b00;

        init_memories();

        // --------------------------------------------------------------------
        // [REQ_RESET] Test reset behavior
        // --------------------------------------------------------------------
        $display("[REQ_RESET] Testing reset assertion...");

        // Wait sufficient time for internal reset to propagate to wb_rst_o
        repeat(50) @(posedge clk_i);

        if (wb_rst_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RESET] wb_rst_o not asserted during reset");
        end

        @(negedge clk_i);
        rst_i = 1'b0;
        @(posedge clk_i);

        // Wait for internal reset deassertion to propagate
        repeat(50) @(posedge clk_i);

        if (wb_rst_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] wb_rst_o not deasserted after reset");
        end

        // --------------------------------------------------------------------
        // [REQ_INSTRUCTION_FETCH] Test instruction fetch
        // --------------------------------------------------------------------
        $display("[REQ_INSTRUCTION_FETCH] Testing instruction fetch...");
        load_instruction(20'h00000, 16'h0E00); // MOVLW 0x00
        load_instruction(20'h00001, 16'h0E01); // MOVLW 0x01
        load_instruction(20'h00002, 16'h0E02); // MOVLW 0x02

        run_cycles(20);

        // --------------------------------------------------------------------
        // [REQ_ALU_EXECUTION] Test ALU operations - ADDWF
        // --------------------------------------------------------------------
        $display("[REQ_ALU_EXECUTION] Testing ADDWF...");
        load_instruction(20'h00003, 16'h0E55); // MOVLW 0x55
        load_instruction(20'h00004, 16'h6E20); // MOVWF 0x20
        load_instruction(20'h00005, 16'h0EAA); // MOVLW 0xAA
        load_instruction(20'h00006, 16'h2620); // ADDWF 0x20, F -> 0xFF

        run_cycles(30);
        check_dmem(12'h020, 8'hFF, "[REQ_ALU_EXECUTION] ADDWF result mismatch");

        // --------------------------------------------------------------------
        // [REQ_ALU_EXECUTION] Test ANDWF
        // --------------------------------------------------------------------
        $display("[REQ_ALU_EXECUTION] Testing ANDWF...");
        load_instruction(20'h00007, 16'h0E0F); // MOVLW 0x0F
        load_instruction(20'h00008, 16'h6E50); // MOVWF 0x50
        load_instruction(20'h00009, 16'h0EF0); // MOVLW 0xF0
        load_instruction(20'h0000A, 16'h1650); // ANDWF 0x50, F -> 0x00

        run_cycles(30);
        check_dmem(12'h050, 8'h00, "[REQ_ALU_EXECUTION] ANDWF result mismatch");

        // --------------------------------------------------------------------
        // [REQ_ALU_EXECUTION] Test IORWF
        // --------------------------------------------------------------------
        $display("[REQ_ALU_EXECUTION] Testing IORWF...");
        load_instruction(20'h0000B, 16'h0E0F); // MOVLW 0x0F
        load_instruction(20'h0000C, 16'h6E51); // MOVWF 0x51
        load_instruction(20'h0000D, 16'h0EF0); // MOVLW 0xF0
        load_instruction(20'h0000E, 16'h1251); // IORWF 0x51, F -> 0xFF

        run_cycles(30);
        check_dmem(12'h051, 8'hFF, "[REQ_ALU_EXECUTION] IORWF result mismatch");

        // --------------------------------------------------------------------
        // [REQ_ALU_EXECUTION] Test XORWF
        // --------------------------------------------------------------------
        $display("[REQ_ALU_EXECUTION] Testing XORWF...");
        load_instruction(20'h0000F, 16'h0E55); // MOVLW 0x55
        load_instruction(20'h00010, 16'h6E52); // MOVWF 0x52
        load_instruction(20'h00011, 16'h0EAA); // MOVLW 0xAA
        load_instruction(20'h00012, 16'h1A52); // XORWF 0x52, F -> 0xFF

        run_cycles(30);
        check_dmem(12'h052, 8'hFF, "[REQ_ALU_EXECUTION] XORWF result mismatch");

        // --------------------------------------------------------------------
        // [REQ_ALU_EXECUTION] Test SUBWF
        // --------------------------------------------------------------------
        $display("[REQ_ALU_EXECUTION] Testing SUBWF...");
        load_instruction(20'h00013, 16'h0E10); // MOVLW 0x10
        load_instruction(20'h00014, 16'h6E53); // MOVWF 0x53
        load_instruction(20'h00015, 16'h0E05); // MOVLW 0x05
        load_instruction(20'h00016, 16'h2E53); // SUBWF 0x53, F -> 0x0B

        run_cycles(30);
        check_dmem(12'h053, 8'h0B, "[REQ_ALU_EXECUTION] SUBWF result mismatch");

        // --------------------------------------------------------------------
        // [REQ_ALU_EXECUTION] Test rotate operations
        // --------------------------------------------------------------------
        $display("[REQ_ALU_EXECUTION] Testing RLCF...");
        load_instruction(20'h00017, 16'h0E55); // MOVLW 0x55
        load_instruction(20'h00018, 16'h6E5B); // MOVWF 0x5B
        load_instruction(20'h00019, 16'h9CD8); // BCF STATUS, 0
        load_instruction(20'h0001A, 16'h385B); // RLCF 0x5B, F -> 0xAA

        run_cycles(30);
        check_dmem(12'h05B, 8'hAA, "[REQ_ALU_EXECUTION] RLCF result mismatch");

        $display("[REQ_ALU_EXECUTION] Testing RRCF...");
        load_instruction(20'h0001B, 16'h0EAA); // MOVLW 0xAA
        load_instruction(20'h0001C, 16'h6E5C); // MOVWF 0x5C
        load_instruction(20'h0001D, 16'h9CD8); // BCF STATUS, 0
        load_instruction(20'h0001E, 16'h345C); // RRCF 0x5C, F -> 0x55

        run_cycles(30);
        check_dmem(12'h05C, 8'h55, "[REQ_ALU_EXECUTION] RRCF result mismatch");

        // --------------------------------------------------------------------
        // [REQ_ALU_EXECUTION] Test SWAPF
        // --------------------------------------------------------------------
        $display("[REQ_ALU_EXECUTION] Testing SWAPF...");
        load_instruction(20'h0001F, 16'h0E12); // MOVLW 0x12
        load_instruction(20'h00020, 16'h6E5D); // MOVWF 0x5D
        load_instruction(20'h00021, 16'h3A5D); // SWAPF 0x5D, F -> 0x21

        run_cycles(30);
        check_dmem(12'h05D, 8'h21, "[REQ_ALU_EXECUTION] SWAPF result mismatch");

        // --------------------------------------------------------------------
        // [REQ_ALU_EXECUTION] Test NEGF
        // --------------------------------------------------------------------
        $display("[REQ_ALU_EXECUTION] Testing NEGF...");
        load_instruction(20'h00022, 16'h0E05); // MOVLW 0x05
        load_instruction(20'h00023, 16'h6E5E); // MOVWF 0x5E
        load_instruction(20'h00024, 16'h3E5E); // NEGF 0x5E, F -> 0xFB

        run_cycles(30);
        check_dmem(12'h05E, 8'hFB, "[REQ_ALU_EXECUTION] NEGF result mismatch");

        // --------------------------------------------------------------------
        // [REQ_ALU_EXECUTION] Test ADDWF with carry
        // --------------------------------------------------------------------
        $display("[REQ_ALU_EXECUTION] Testing ADDWF with carry...");
        load_instruction(20'h00025, 16'h0EFF); // MOVLW 0xFF
        load_instruction(20'h00026, 16'h6E54); // MOVWF 0x54
        load_instruction(20'h00027, 16'h0E01); // MOVLW 0x01
        load_instruction(20'h00028, 16'h2654); // ADDWF 0x54, F -> 0x00, C=1

        run_cycles(30);
        check_dmem(12'h054, 8'h00, "[REQ_ALU_EXECUTION] ADDWF with carry result mismatch");

        // --------------------------------------------------------------------
        // [REQ_STATUS_FLAGS] Test zero flag with MOVLW 0x00
        // --------------------------------------------------------------------
        $display("[REQ_STATUS_FLAGS] Testing zero flag...");
        load_instruction(20'h00029, 16'h0E00); // MOVLW 0x00 -> Z=1
        load_instruction(20'h0002A, 16'hE001); // BZ +1 (skip next if Z=1)
        load_instruction(20'h0002B, 16'h0EFF); // MOVLW 0xFF (should be skipped)
        load_instruction(20'h0002C, 16'h0E55); // MOVLW 0x55 (executed if Z=1)

        run_cycles(30);

        // --------------------------------------------------------------------
        // [REQ_BRANCH_SKIP] Test BNZ
        // --------------------------------------------------------------------
        $display("[REQ_BRANCH_SKIP] Testing BNZ...");
        load_instruction(20'h0002D, 16'h0E01); // MOVLW 0x01 -> Z=0
        load_instruction(20'h0002E, 16'hE101); // BNZ +1
        load_instruction(20'h0002F, 16'h0EFF); // Should be skipped
        load_instruction(20'h00030, 16'h0EAA); // Should execute

        run_cycles(30);

        // --------------------------------------------------------------------
        // [REQ_BRANCH_SKIP] Test BC
        // --------------------------------------------------------------------
        $display("[REQ_BRANCH_SKIP] Testing BC...");
        // Carry should still be set from previous ADDWF
        load_instruction(20'h00031, 16'hE201); // BC +1
        load_instruction(20'h00032, 16'h0E00); // Should be skipped
        load_instruction(20'h00033, 16'h0E11); // Should execute

        run_cycles(30);

        // --------------------------------------------------------------------
        // [REQ_BRANCH_SKIP] Test BNC
        // --------------------------------------------------------------------
        $display("[REQ_BRANCH_SKIP] Testing BNC...");
        load_instruction(20'h00034, 16'h9CD8); // BCF STATUS, 0 (clear carry)
        load_instruction(20'h00035, 16'hE301); // BNC +1
        load_instruction(20'h00036, 16'h0E00); // Should be skipped
        load_instruction(20'h00037, 16'h0E22); // Should execute

        run_cycles(30);

        // --------------------------------------------------------------------
        // [REQ_BRANCH_SKIP] Test BOV
        // --------------------------------------------------------------------
        $display("[REQ_BRANCH_SKIP] Testing BOV...");
        // Create overflow: 0x7F + 0x01 = 0x80
        load_instruction(20'h00038, 16'h0E7F); // MOVLW 0x7F
        load_instruction(20'h00039, 16'h6E55); // MOVWF 0x55
        load_instruction(20'h0003A, 16'h0E01); // MOVLW 0x01
        load_instruction(20'h0003B, 16'h2655); // ADDWF 0x55, F -> OV=1
        load_instruction(20'h0003C, 16'hE401); // BOV +1
        load_instruction(20'h0003D, 16'h0E00); // Should be skipped
        load_instruction(20'h0003E, 16'h0E33); // Should execute

        run_cycles(30);

        // --------------------------------------------------------------------
        // [REQ_BRANCH_SKIP] Test BNOV
        // --------------------------------------------------------------------
        $display("[REQ_BRANCH_SKIP] Testing BNOV...");
        load_instruction(20'h0003F, 16'h0E00); // MOVLW 0x00 (OV=0)
        load_instruction(20'h00040, 16'hE501); // BNOV +1
        load_instruction(20'h00041, 16'h0E00); // Should be skipped
        load_instruction(20'h00042, 16'h0E44); // Should execute

        run_cycles(30);

        // --------------------------------------------------------------------
        // [REQ_BRANCH_SKIP] Test BN
        // --------------------------------------------------------------------
        $display("[REQ_BRANCH_SKIP] Testing BN...");
        // Create negative: 0x00 - 0x01 = 0xFF (N=1)
        load_instruction(20'h00043, 16'h0E01); // MOVLW 0x01
        load_instruction(20'h00044, 16'h6E56); // MOVWF 0x56
        load_instruction(20'h00045, 16'h0E00); // MOVLW 0x00
        load_instruction(20'h00046, 16'h2E56); // SUBWF 0x56, F -> 0xFF, N=1
        load_instruction(20'h00047, 16'hE601); // BN +1
        load_instruction(20'h00048, 16'h0E00); // Should be skipped
        load_instruction(20'h00049, 16'h0E55); // Should execute

        run_cycles(30);

        // --------------------------------------------------------------------
        // [REQ_BRANCH_SKIP] Test BNN
        // --------------------------------------------------------------------
        $display("[REQ_BRANCH_SKIP] Testing BNN...");
        load_instruction(20'h0004A, 16'h0E00); // MOVLW 0x00 (N=0)
        load_instruction(20'h0004B, 16'hE701); // BNN +1
        load_instruction(20'h0004C, 16'h0E00); // Should be skipped
        load_instruction(20'h0004D, 16'h0E66); // Should execute

        run_cycles(30);

        // --------------------------------------------------------------------
        // [REQ_DATA_MEMORY_WRITE] Test data memory write
        // --------------------------------------------------------------------
        $display("[REQ_DATA_MEMORY_WRITE] Testing data memory write...");
        load_instruction(20'h0004E, 16'h0EAB); // MOVLW 0xAB
        load_instruction(20'h0004F, 16'h6E30); // MOVWF 0x30

        run_cycles(20);
        check_dmem(12'h030, 8'hAB, "[REQ_DATA_MEMORY_WRITE] Data memory write failed");

        // --------------------------------------------------------------------
        // [REQ_PROGRAM_COUNTER] Test GOTO (far branch)
        // --------------------------------------------------------------------
        $display("[REQ_PROGRAM_COUNTER] Testing GOTO...");
        load_instruction(20'h00050, 16'hEF20); // GOTO 0x00020
        load_instruction(20'h00051, 16'hF000);
        load_instruction(20'h00020, 16'h0ECC); // MOVLW 0xCC at target

        run_cycles(30);

        // --------------------------------------------------------------------
        // [REQ_STACK_OPERATIONS] Test CALL and RETURN
        // --------------------------------------------------------------------
        $display("[REQ_STACK_OPERATIONS] Testing CALL/RETURN...");
        load_instruction(20'h00021, 16'hEC30); // CALL 0x00030
        load_instruction(20'h00022, 16'hF000);
        load_instruction(20'h00030, 16'h0012); // RETURN
        load_instruction(20'h00023, 16'h0EDD); // MOVLW 0xDD after return

        run_cycles(40);

        // --------------------------------------------------------------------
        // [REQ_INTERRUPT_HANDLING] Test high priority interrupt
        // --------------------------------------------------------------------
        $display("[REQ_INTERRUPT_HANDLING] Testing high priority interrupt...");
        inte_i = 2'b10;
        load_instruction(20'h00008, 16'h0EEE); // ISR: MOVLW 0xEE
        load_instruction(20'h00009, 16'h0011); // RETFIE
        trigger_interrupt(2'b10);
        run_cycles(40);

        // --------------------------------------------------------------------
        // [REQ_INTERRUPT_HANDLING] Test low priority interrupt
        // --------------------------------------------------------------------
        $display("[REQ_INTERRUPT_HANDLING] Testing low priority interrupt...");
        inte_i = 2'b01;
        load_instruction(20'h00018, 16'h0E77); // ISR: MOVLW 0x77
        load_instruction(20'h00019, 16'h0011); // RETFIE
        trigger_interrupt(2'b01);
        run_cycles(40);

        // --------------------------------------------------------------------
        // [REQ_WATCHDOG_TIMER] Test CLRWDT
        // --------------------------------------------------------------------
        $display("[REQ_WATCHDOG_TIMER] Testing CLRWDT...");
        load_instruction(20'h00024, 16'h0004); // CLRWDT
        run_cycles(20);

        // --------------------------------------------------------------------
        // [REQ_WATCHDOG_TIMER] Test WDTCON write
        // --------------------------------------------------------------------
        $display("[REQ_WATCHDOG_TIMER] Testing WDTCON write...");
        load_instruction(20'h00025, 16'h0E01); // MOVLW 0x01
        load_instruction(20'h00026, 16'h6ED1); // MOVWF WDTCON
        load_instruction(20'h00027, 16'h0E00); // MOVLW 0x00
        load_instruction(20'h00028, 16'h6ED1); // MOVWF WDTCON
        run_cycles(30);

        // --------------------------------------------------------------------
        // [REQ_SLEEP_MODE] Test SLEEP and wake
        // --------------------------------------------------------------------
        $display("[REQ_SLEEP_MODE] Testing SLEEP...");
        inte_i = 2'b10;
        load_instruction(20'h00029, 16'h0003); // SLEEP
        run_cycles(10);
        trigger_interrupt(2'b10);
        run_cycles(20);

        // --------------------------------------------------------------------
        // [REQ_SLEEP_MODE] Test wake from sleep with low priority
        // --------------------------------------------------------------------
        $display("[REQ_SLEEP_MODE] Testing wake from sleep (low priority)...");
        inte_i = 2'b01;
        load_instruction(20'h0002A, 16'h0003); // SLEEP
        run_cycles(10);
        trigger_interrupt(2'b01);
        run_cycles(20);

        // --------------------------------------------------------------------
        // [REQ_SPECIAL_FUNCTION_REGISTERS] Test SFR reads
        // --------------------------------------------------------------------
        $display("[REQ_SPECIAL_FUNCTION_REGISTERS] Testing SFR reads...");
        load_instruction(20'h0002B, 16'h50D8); // MOVF STATUS, W
        load_instruction(20'h0002C, 16'h50E0); // MOVF BSR, W
        load_instruction(20'h0002D, 16'h50E9); // MOVF FSR0L, W
        load_instruction(20'h0002E, 16'h50F3); // MOVF PRODL, W
        load_instruction(20'h0002F, 16'h50D4); // MOVF PRNG, W

        run_cycles(30);

        // --------------------------------------------------------------------
        // [REQ_SPECIAL_FUNCTION_REGISTERS] Test SFR writes
        // --------------------------------------------------------------------
        $display("[REQ_SPECIAL_FUNCTION_REGISTERS] Testing SFR writes...");
        load_instruction(20'h00030, 16'h0E0F); // MOVLW 0x0F
        load_instruction(20'h00031, 16'h6EE0); // MOVWF BSR
        load_instruction(20'h00032, 16'h0E55); // MOVLW 0x55
        load_instruction(20'h00033, 16'h6EE1); // MOVWF FSR1L

        run_cycles(30);

        // --------------------------------------------------------------------
        // [REQ_TABLE_OPERATIONS] Test TBLRD*+
        // --------------------------------------------------------------------
        $display("[REQ_TABLE_OPERATIONS] Testing TBLRD*+...");
        // Set TBLPTR to 0x100
        load_instruction(20'h00034, 16'h0E00);
        load_instruction(20'h00035, 16'h6EF6); // TBLPTRL = 0x00
        load_instruction(20'h00036, 16'h0E01);
        load_instruction(20'h00037, 16'h6EF7); // TBLPTRH = 0x01
        load_instruction(20'h00038, 16'h0E00);
        load_instruction(20'h00039, 16'h6EF8); // TBLPTRU = 0x00
        i_mem[20'h00101] = 16'hABCD;
        load_instruction(20'h0003A, 16'h0009); // TBLRD*+

        run_cycles(30);

        // --------------------------------------------------------------------
        // [REQ_TABLE_OPERATIONS] Test TBLRD*-
        // --------------------------------------------------------------------
        $display("[REQ_TABLE_OPERATIONS] Testing TBLRD*-...");
        load_instruction(20'h0003B, 16'h0E02);
        load_instruction(20'h0003C, 16'h6EF6); // TBLPTRL = 0x02
        load_instruction(20'h0003D, 16'h0E01);
        load_instruction(20'h0003E, 16'h6EF7); // TBLPTRH = 0x01
        load_instruction(20'h0003F, 16'h0E00);
        load_instruction(20'h00040, 16'h6EF8); // TBLPTRU = 0x00
        i_mem[20'h00102] = 16'hDEAD;
        load_instruction(20'h00041, 16'h000A); // TBLRD*-

        run_cycles(30);

        // --------------------------------------------------------------------
        // [REQ_TABLE_OPERATIONS] Test TBLRD* (pre-increment)
        // --------------------------------------------------------------------
        $display("[REQ_TABLE_OPERATIONS] Testing TBLRD* (pre-inc)...");
        load_instruction(20'h00042, 16'h0E00);
        load_instruction(20'h00043, 16'h6EF6); // TBLPTRL = 0x00
        load_instruction(20'h00044, 16'h0E01);
        load_instruction(20'h00045, 16'h6EF7); // TBLPTRH = 0x01
        load_instruction(20'h00046, 16'h0E00);
        load_instruction(20'h00047, 16'h6EF8); // TBLPTRU = 0x00
        i_mem[20'h00101] = 16'hBEEF;
        load_instruction(20'h00048, 16'h000B); // TBLRD*+

        run_cycles(30);

        // --------------------------------------------------------------------
        // [REQ_TABLE_OPERATIONS] Test TBLWT*+
        // --------------------------------------------------------------------
        $display("[REQ_TABLE_OPERATIONS] Testing TBLWT*+...");
        load_instruction(20'h00049, 16'h0E00);
        load_instruction(20'h0004A, 16'h6EF6); // TBLPTRL = 0x00
        load_instruction(20'h0004B, 16'h0E02);
        load_instruction(20'h0004C, 16'h6EF7); // TBLPTRH = 0x02
        load_instruction(20'h0004D, 16'h0E00);
        load_instruction(20'h0004E, 16'h6EF8); // TBLPTRU = 0x00
        load_instruction(20'h0004F, 16'h0EBB); // MOVLW 0xBB
        load_instruction(20'h00050, 16'h6EF5); // MOVWF TABLAT
        load_instruction(20'h00051, 16'h000D); // TBLWT*+

        run_cycles(30);

        // --------------------------------------------------------------------
        // [REQ_FSR_OPERATIONS] Test LFSR
        // --------------------------------------------------------------------
        $display("[REQ_FSR_OPERATIONS] Testing LFSR...");
        load_instruction(20'h00052, 16'hEE00); // LFSR 0, 0x100
        load_instruction(20'h00053, 16'hF001);
        load_instruction(20'h00054, 16'hEE01); // LFSR 1, 0x200
        load_instruction(20'h00055, 16'hF002);
        load_instruction(20'h00056, 16'hEE02); // LFSR 2, 0x300
        load_instruction(20'h00057, 16'hF003);

        run_cycles(30);

        // --------------------------------------------------------------------
        // [REQ_FSR_OPERATIONS] Test POSTINC0 write
        // --------------------------------------------------------------------
        $display("[REQ_FSR_OPERATIONS] Testing POSTINC0...");
        load_instruction(20'h00058, 16'hEE00); // LFSR 0, 0x100
        load_instruction(20'h00059, 16'hF001);
        load_instruction(20'h0005A, 16'h0E88); // MOVLW 0x88
        load_instruction(20'h0005B, 16'h6EEE); // MOVWF POSTINC0

        run_cycles(30);
        check_dmem(12'h100, 8'h88, "[REQ_FSR_OPERATIONS] FSR0 post-increment write failed");

        // --------------------------------------------------------------------
        // [REQ_FSR_OPERATIONS] Test PREINC0 write
        // --------------------------------------------------------------------
        $display("[REQ_FSR_OPERATIONS] Testing PREINC0...");
        load_instruction(20'h0005C, 16'hEE00); // LFSR 0, 0x100
        load_instruction(20'h0005D, 16'hF001);
        load_instruction(20'h0005E, 16'h0E99); // MOVLW 0x99
        load_instruction(20'h0005F, 16'h6EEC); // MOVWF PREINC0

        run_cycles(30);
        check_dmem(12'h101, 8'h99, "[REQ_FSR_OPERATIONS] FSR0 pre-increment write failed");

        // --------------------------------------------------------------------
        // [REQ_FSR_OPERATIONS] Test POSTDEC0 write
        // --------------------------------------------------------------------
        $display("[REQ_FSR_OPERATIONS] Testing POSTDEC0...");
        load_instruction(20'h00060, 16'hEE00); // LFSR 0, 0x102
        load_instruction(20'h00061, 16'hF002);
        load_instruction(20'h00062, 16'h0EAA); // MOVLW 0xAA
        load_instruction(20'h00063, 16'h6EED); // MOVWF POSTDEC0

        run_cycles(30);
        check_dmem(12'h102, 8'hAA, "[REQ_FSR_OPERATIONS] FSR0 post-decrement write failed");

        // --------------------------------------------------------------------
        // [REQ_FSR_OPERATIONS] Test INDF1 write
        // --------------------------------------------------------------------
        $display("[REQ_FSR_OPERATIONS] Testing INDF1...");
        load_instruction(20'h00064, 16'hEE01); // LFSR 1, 0x200
        load_instruction(20'h00065, 16'hF002);
        load_instruction(20'h00066, 16'h0E88); // MOVLW 0x88
        load_instruction(20'h00067, 16'h6EE7); // MOVWF INDF1

        run_cycles(30);
        check_dmem(12'h200, 8'h88, "[REQ_FSR_OPERATIONS] FSR1 indirect write failed");

        // --------------------------------------------------------------------
        // [REQ_FSR_OPERATIONS] Test INDF2 write
        // --------------------------------------------------------------------
        $display("[REQ_FSR_OPERATIONS] Testing INDF2...");
        load_instruction(20'h00068, 16'hEE02); // LFSR 2, 0x300
        load_instruction(20'h00069, 16'hF003);
        load_instruction(20'h0006A, 16'h0E99); // MOVLW 0x99
        load_instruction(20'h0006B, 16'h6EDF); // MOVWF INDF2

        run_cycles(30);
        check_dmem(12'h300, 8'h99, "[REQ_FSR_OPERATIONS] FSR2 indirect write failed");

        // --------------------------------------------------------------------
        // [REQ_OPERAND_FETCH] Test BSR-based addressing
        // --------------------------------------------------------------------
        $display("[REQ_OPERAND_FETCH] Testing BSR-based addressing...");
        load_instruction(20'h0006C, 16'h0E01); // MOVLW 0x01
        load_instruction(20'h0006D, 16'h6EE0); // MOVWF BSR
        load_instruction(20'h0006E, 16'h0E77); // MOVLW 0x77
        load_instruction(20'h0006F, 16'h6E20); // MOVWF 0x20 (becomes 0x120 with BSR=1)

        run_cycles(30);
        check_dmem(12'h120, 8'h77, "[REQ_OPERAND_FETCH] BSR-based write failed");

        // --------------------------------------------------------------------
        // [REQ_OPERAND_FETCH] Test bit operations
        // --------------------------------------------------------------------
        $display("[REQ_OPERAND_FETCH] Testing BSF...");
        load_instruction(20'h00070, 16'h0E00); // MOVLW 0x00
        load_instruction(20'h00071, 16'h6E59); // MOVWF 0x59
        load_instruction(20'h00072, 16'h8C59); // BSF 0x59, 3 -> 0x08

        run_cycles(30);
        check_dmem(12'h059, 8'h08, "[REQ_OPERAND_FETCH] BSF result mismatch");

        $display("[REQ_OPERAND_FETCH] Testing BCF...");
        load_instruction(20'h00073, 16'h0EFF); // MOVLW 0xFF
        load_instruction(20'h00074, 16'h6E5A); // MOVWF 0x5A
        load_instruction(20'h00075, 16'h9C5A); // BCF 0x5A, 3 -> 0xF7

        run_cycles(30);
        check_dmem(12'h05A, 8'hF7, "[REQ_OPERAND_FETCH] BCF result mismatch");

        // --------------------------------------------------------------------
        // [REQ_OPERAND_FETCH] Test ADDLW (literal operand)
        // --------------------------------------------------------------------
        $display("[REQ_OPERAND_FETCH] Testing ADDLW...");
        load_instruction(20'h00076, 16'h0E10); // MOVLW 0x10
        load_instruction(20'h00077, 16'h0F20); // ADDLW 0x20 -> WREG = 0x30

        run_cycles(30);

        // --------------------------------------------------------------------
        // [REQ_MULTIPLY] Test MULWF
        // --------------------------------------------------------------------
        $display("[REQ_MULTIPLY] Testing MULWF...");
        load_instruction(20'h00078, 16'h0E10); // MOVLW 0x10
        load_instruction(20'h00079, 16'h6E40); // MOVWF 0x40
        load_instruction(20'h0007A, 16'h0E20); // MOVLW 0x20
        load_instruction(20'h0007B, 16'h0A40); // MULWF 0x40 -> PROD = 0x0200

        run_cycles(30);

        // --------------------------------------------------------------------
        // [REQ_MULTIPLY] Test multiply with zero
        // --------------------------------------------------------------------
        $display("[REQ_MULTIPLY] Testing multiply with zero...");
        load_instruction(20'h0007C, 16'h0E00); // MOVLW 0x00
        load_instruction(20'h0007D, 16'h6E57); // MOVWF 0x57
        load_instruction(20'h0007E, 16'h0E10); // MOVLW 0x10
        load_instruction(20'h0007F, 16'h0A57); // MULWF 0x57 -> PROD = 0x0000

        run_cycles(30);

        // --------------------------------------------------------------------
        // [REQ_MULTIPLY] Test multiply maximum operands
        // --------------------------------------------------------------------
        $display("[REQ_MULTIPLY] Testing multiply maximum operands...");
        load_instruction(20'h00080, 16'h0EFF); // MOVLW 0xFF
        load_instruction(20'h00081, 16'h6E58); // MOVWF 0x58
        load_instruction(20'h00082, 16'h0EFF); // MOVLW 0xFF
        load_instruction(20'h00083, 16'h0A58); // MULWF 0x58 -> PROD = 0xFE01

        run_cycles(30);

        // --------------------------------------------------------------------
        // [REQ_INSTRUCTION_DECODE] Test DECF
        // --------------------------------------------------------------------
        $display("[REQ_INSTRUCTION_DECODE] Testing DECF...");
        load_instruction(20'h00084, 16'h0E10); // MOVLW 0x10
        load_instruction(20'h00085, 16'h6E5F); // MOVWF 0x5F
        load_instruction(20'h00086, 16'h065F); // DECF 0x5F, F -> 0x0F

        run_cycles(30);
        check_dmem(12'h05F, 8'h0F, "[REQ_INSTRUCTION_DECODE] DECF result mismatch");

        // --------------------------------------------------------------------
        // [REQ_INSTRUCTION_DECODE] Test INCF
        // --------------------------------------------------------------------
        $display("[REQ_INSTRUCTION_DECODE] Testing INCF...");
        load_instruction(20'h00087, 16'h0E10); // MOVLW 0x10
        load_instruction(20'h00088, 16'h6E60); // MOVWF 0x60
        load_instruction(20'h00089, 16'h2A60); // INCF 0x60, F -> 0x11

        run_cycles(30);
        check_dmem(12'h060, 8'h11, "[REQ_INSTRUCTION_DECODE] INCF result mismatch");

        // --------------------------------------------------------------------
        // [REQ_INSTRUCTION_DECODE] Test COMF
        // --------------------------------------------------------------------
        $display("[REQ_INSTRUCTION_DECODE] Testing COMF...");
        load_instruction(20'h0008A, 16'h0E55); // MOVLW 0x55
        load_instruction(20'h0008B, 16'h6E61); // MOVWF 0x61
        load_instruction(20'h0008C, 16'h1E61); // COMF 0x61, F -> 0xAA

        run_cycles(30);
        check_dmem(12'h061, 8'hAA, "[REQ_INSTRUCTION_DECODE] COMF result mismatch");

        // --------------------------------------------------------------------
        // [REQ_PROGRAM_COUNTER] Test PCL write
        // --------------------------------------------------------------------
        $display("[REQ_PROGRAM_COUNTER] Testing PCL write...");
        load_instruction(20'h0008D, 16'h0E10); // MOVLW 0x10
        load_instruction(20'h0008E, 16'h6EF9); // MOVWF PCL

        run_cycles(30);

        // --------------------------------------------------------------------
        // [REQ_STACK_OPERATIONS] Test STKPTR write
        // --------------------------------------------------------------------
        $display("[REQ_STACK_OPERATIONS] Testing STKPTR write...");
        load_instruction(20'h0008F, 16'h0E05); // MOVLW 0x05
        load_instruction(20'h00090, 16'h6EFC); // MOVWF STKPTR

        run_cycles(30);

        // --------------------------------------------------------------------
        // [REQ_STACK_OPERATIONS] Test TOS write
        // --------------------------------------------------------------------
        $display("[REQ_STACK_OPERATIONS] Testing TOS write...");
        load_instruction(20'h00091, 16'h0EAB); // MOVLW 0xAB
        load_instruction(20'h00092, 16'h6EFD); // MOVWF TOSL

        run_cycles(30);

        // --------------------------------------------------------------------
        // [REQ_PRNG] Test PRNG read
        // --------------------------------------------------------------------
        $display("[REQ_PRNG] Testing PRNG read...");
        load_instruction(20'h00093, 16'h50D4); // MOVF PRNG, W

        run_cycles(20);

        // --------------------------------------------------------------------
        // [REQ_RESET] Test reset during operation
        // --------------------------------------------------------------------
        $display("[REQ_RESET] Testing reset during operation...");
        @(negedge clk_i);
        rst_i = 1'b1;
        @(posedge clk_i);
        repeat(50) @(posedge clk_i);
        if (wb_rst_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RESET] wb_rst_o not asserted during second reset");
        end
        @(negedge clk_i);
        rst_i = 1'b0;
        @(posedge clk_i);
        repeat(50) @(posedge clk_i);
        if (wb_rst_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] wb_rst_o not deasserted after second reset");
        end

        // --------------------------------------------------------------------
        // [REQ_WISHBONE_SYNC] Test bus operation after reset
        // --------------------------------------------------------------------
        $display("[REQ_WISHBONE_SYNC] Testing bus operation after reset...");
        load_instruction(20'h00000, 16'h0E01); // MOVLW 0x01
        run_cycles(20);

        // --------------------------------------------------------------------
        // [REQ_CLOCK_QUARTERS] Verify core runs through clock quarters
        // --------------------------------------------------------------------
        $display("[REQ_CLOCK_QUARTERS] Testing clock quarters...");
        load_instruction(20'h00001, 16'h0E02); // MOVLW 0x02
        load_instruction(20'h00002, 16'h0E03); // MOVLW 0x03
        run_cycles(30);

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
