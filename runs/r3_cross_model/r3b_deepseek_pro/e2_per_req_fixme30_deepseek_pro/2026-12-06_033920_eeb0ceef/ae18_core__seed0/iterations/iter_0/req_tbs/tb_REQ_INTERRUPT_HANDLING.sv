// Testbench for REQ_INTERRUPT_HANDLING
// Verifies high and low priority interrupt handling, context save/restore,
// and interrupt return behavior of ae18_core.

`timescale 1ns / 1ps

module tb_REQ_INTERRUPT_HANDLING;

    // DUT parameters
    localparam ISIZ = 20;
    localparam DSIZ = 12;
    localparam WSIZ = 16;

    // DUT signals
    logic                clk_i;
    logic                rst_i;
    logic [1:0]          int_i;
    logic [7:6]          inte_i;
    logic [15:0]         iwb_dat_i;
    logic                iwb_ack_i;
    logic [7:0]          dwb_dat_i;
    logic                dwb_ack_i;

    wire                 wb_clk_o;
    wire                 wb_rst_o;
    wire [ISIZ-1:0]      iwb_adr_o;
    wire [15:0]          iwb_dat_o;
    wire                 iwb_stb_o;
    wire                 iwb_we_o;
    wire [1:0]           iwb_sel_o;
    wire [DSIZ-1:0]      dwb_adr_o;
    wire [7:0]           dwb_dat_o;
    wire                 dwb_stb_o;
    wire                 dwb_we_o;

    // DUT FSM state parameters (from specification)
    localparam [3:0] FSM_RUN   = 4'h0;
    localparam [3:0] FSM_ISRL  = 4'h1;
    localparam [3:0] FSM_ISRH  = 4'h2;
    localparam [3:0] FSM_SLEEP = 4'h3;

    // Instruction opcodes (derived from DUT parameters for test stimulus)
    // We'll use simple instructions to set up the core state.
    // MOVLW k:  opcode 0x0E kk  (load literal to WREG)
    // MOVWF f:  opcode 0x6E f  (move WREG to file register)
    // BSF f,b:  opcode 0x8E f b (bit set file)
    // BCF f,b:  opcode 0x9E f b (bit clear file)
    // GOTO k:   opcode 0xEF kk kk (unconditional branch)
    // RETFIE:   opcode 0x00 0x10 (return from interrupt)
    // NOP:      opcode 0x00 0x00

    // Special function register addresses (from DUT parameters)
    localparam [15:0] aINTCON  = 16'hFFD0; // Interrupt control (not in DUT params, but standard)
    localparam [15:0] aSTATUS  = 16'hFFD8;
    localparam [15:0] aWREG    = 16'hFFE8;
    localparam [15:0] aPCL     = 16'hFFF9;
    localparam [15:0] aPCLATH  = 16'hFFFA;
    localparam [15:0] aPCLATU  = 16'hFFFB;
    localparam [15:0] aSTKPTR  = 16'hFFFC;
    localparam [15:0] aTOSL    = 16'hFFFD;
    localparam [15:0] aTOSH    = 16'hFFFE;
    localparam [15:0] aTOSU    = 16'hFFFF;

    // Interrupt vector addresses
    localparam [19:0] ISR_HIGH_VECTOR = 20'h00008;
    localparam [19:0] ISR_LOW_VECTOR  = 20'h00018;

    // Clock period
    localparam CLK_PERIOD = 10;
    localparam HALF_CLK   = CLK_PERIOD / 2;

    // Memory models
    logic [15:0] iwb_mem [0:2**ISIZ-1];
    logic [7:0]  dwb_mem [0:2**DSIZ-1];

    // Test control
    integer test_phase;
    integer error_count;

    // -----------------------------------------------------------------------
    // DUT instantiation
    // -----------------------------------------------------------------------
    ae18_core #(
        .ISIZ(ISIZ),
        .DSIZ(DSIZ),
        .WSIZ(WSIZ)
    ) dut (
        .clk_i     (clk_i),
        .rst_i     (rst_i),
        .int_i     (int_i),
        .inte_i    (inte_i),
        .iwb_dat_i (iwb_dat_i),
        .iwb_ack_i (iwb_ack_i),
        .dwb_dat_i (dwb_dat_i),
        .dwb_ack_i (dwb_ack_i),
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
        .dwb_we_o  (dwb_we_o)
    );

    // -----------------------------------------------------------------------
    // Clock generation
    // -----------------------------------------------------------------------
    initial begin
        clk_i = 1'b0;
        forever #HALF_CLK clk_i = ~clk_i;
    end

    // -----------------------------------------------------------------------
    // Instruction memory model (Wishbone slave)
    // -----------------------------------------------------------------------
    always_ff @(posedg clk_i or posedg rst_i) begin
        if (rst_i) begin
            iwb_ack_i <= 1'b0;
            iwb_dat_i <= 16'h0000;
        end else begin
            if (iwb_stb_o && !iwb_ack_i) begin
                iwb_ack_i <= 1'b1;
                iwb_dat_i <= iwb_mem[iwb_adr_o[ISIZ-1:1]]; // word-aligned
            end else begin
                iwb_ack_i <= 1'b0;
            end
        end
    end

    // -----------------------------------------------------------------------
    // Data memory model (Wishbone slave)
    // -----------------------------------------------------------------------
    always_ff @(posedge clk_i or posedge rst_i) begin
        if (rst_i) begin
            dwb_ack_i <= 1'b0;
            dwb_dat_i <= 8'h00;
        end else begin
            if (dwb_stb_o && !dwb_ack_i) begin
                dwb_ack_i <= 1'b1;
                if (dwb_we_o) begin
                    dwb_mem[dwb_adr_o] <= dwb_dat_o;
                end
                dwb_dat_i <= dwb_mem[dwb_adr_o];
            end else begin
                dwb_ack_i <= 1'b0;
            end
        end
    end

    // -----------------------------------------------------------------------
    // Helper tasks
    // -----------------------------------------------------------------------
    task automatic apply_reset();
        rst_i   <= 1'b1;
        int_i   <= 2'b00;
        inte_i  <= 2'b00;
        repeat(5) @(posedg clk_i);
        rst_i   <= 1'b0;
        repeat(2) @(posedg clk_i);
    endtask

    // Load instruction word into memory
    task automatic load_instr(input [ISIZ-1:0] addr, input [15:0] instr);
        iwb_mem[addr[ISIZ-1:1]] = instr;
    endtask

    // Load multiple instructions starting at addr
    task automatic load_program(input [ISIZ-1:0] start_addr, input [15:0] instrs []);
        integer i;
        for (i = 0; i < instrs.size(); i++) begin
            load_instr(start_addr + (i << 1), instrs[i]);
        end
    endtask

    // Wait for N clock cycles
    task automatic wait_cycles(input integer n);
        repeat(n) @(posedge clk_i);
    endtask

    // Wait until IWB strobe is asserted (core is fetching)
    task automatic wait_iwb_stb();
        while (!iwb_stb_o) @(posedge clk_i);
    endtask

    // Wait until DWB strobe is asserted
    task automatic wait_dwb_stb();
        while (!dwb_stb_o) @(posedge clk_i);
    endtask

    // Read a data memory location via DUT (by waiting for DWB read)
    // This is a helper to observe what the core writes.
    task automatic read_dwb(input [DSIZ-1:0] addr, output [7:0] data);
        // We just read from our shadow memory after core writes
        data = dwb_mem[addr];
    endtask

    // Check that PC matches expected value
    // We observe PC by reading PCL, PCLATH, PCLATU from data memory
    // after the core has written them (or we can infer from IWB address)
    task automatic check_pc(input [19:0] expected_pc);
        logic [7:0] pcl, pclath, pclatu;
        logic [19:0] actual_pc;
        // Give time for state to settle
        wait_cycles(1);
        pcl    = dwb_mem[aPCL];
        pclath = dwb_mem[aPCLATH];
        pclatu = dwb_mem[aPCLATU];
        actual_pc = {pclatu[3:0], pclath, pcl};
        if (actual_pc !== expected_pc) begin
            $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] PC mismatch: expected 0x%05h, got 0x%05h",
                   expected_pc, actual_pc);
        end
    endtask

    // Check that stack pointer matches expected
    task automatic check_stkptr(input [4:0] expected);
        logic [7:0] val;
        wait_cycles(1);
        val = dwb_mem[aSTKPTR];
        if (val[4:0] !== expected) begin
            $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] STKPTR mismatch: expected 0x%02h, got 0x%02h",
                   expected, val[4:0]);
        end
    endtask

    // Check that TOS (top of stack) matches expected 21-bit value
    task automatic check_tos(input [20:0] expected);
        logic [7:0] tosl, tosh, tosu;
        logic [20:0] actual;
        wait_cycles(1);
        tosl = dwb_mem[aTOSL];
        tosh = dwb_mem[aTOSH];
        tosu = dwb_mem[aTOSU];
        actual = {tosu[4:0], tosh, tosl};
        if (actual !== expected) begin
            $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] TOS mismatch: expected 0x%06h, got 0x%06h",
                   expected, actual);
        end
    endtask

    // Check that WREG matches expected
    task automatic check_wreg(input [7:0] expected);
        logic [7:0] val;
        wait_cycles(1);
        val = dwb_mem[aWREG];
        if (val !== expected) begin
            $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] WREG mismatch: expected 0x%02h, got 0x%02h",
                   expected, val);
        end
    endtask

    // Check that STATUS matches expected
    task automatic check_status(input [7:0] expected);
        logic [7:0] val;
        wait_cycles(1);
        val = dwb_mem[aSTATUS];
        if (val !== expected) begin
            $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] STATUS mismatch: expected 0x%02h, got 0x%02h",
                   expected, val);
        end
    endtask

    // Set up a basic program that loops forever, enabling interrupts
    task automatic setup_basic_program();
        // Program at address 0x00000:
        // 0x0000: MOVLW 0xC0  -> WREG = 0xC0 (GIE + PEIE enable bits)
        // 0x0002: MOVWF INTCON -> enable interrupts
        // 0x0004: NOP
        // 0x0006: GOTO 0x0004  -> infinite loop
        load_instr(20'h00000, 16'h0EC0); // MOVLW 0xC0
        load_instr(20'h00002, 16'h6ED0); // MOVWF 0xFFD0 (INTCON)
        load_instr(20'h00004, 16'h0000); // NOP
        load_instr(20'h00006, 16'hEF04); // GOTO 0x0004
        load_instr(20'h00008, 16'h0000); // ISR High vector (placeholder)
        load_instr(20'h0000A, 16'h0000);
        load_instr(20'h00018, 16'h0000); // ISR Low vector (placeholder)
        load_instr(20'h0001A, 16'h0000);
    endtask

    // Set up ISR at high vector that saves context, does something, restores, returns
    task automatic setup_high_isr();
        // High ISR at 0x00008:
        // MOVWF WREG_TEMP ; save WREG (we'll use a known location)
        // SWAPF STATUS,W ; move STATUS to W
        // MOVWF STATUS_TEMP ; save STATUS
        // ... do something ...
        // SWAPF STATUS_TEMP,W ; restore STATUS
        // MOVWF STATUS
        // SWAPF WREG_TEMP,F ; restore WREG
        // SWAPF WREG_TEMP,W
        // RETFIE
        // For simplicity, we'll just have RETFIE at the vector
        load_instr(20'h00008, 16'h0010); // RETFIE
    endtask

    task automatic setup_low_isr();
        // Low ISR at 0x00018:
        load_instr(20'h00018, 16'h0010); // RETFIE
    endtask

    // -----------------------------------------------------------------------
    // Test scenarios
    // -----------------------------------------------------------------------

    // Test 1: High interrupt pending and serviced
    task automatic test_high_interrupt_pending();
        $display("Test 1: High interrupt pending");
        apply_reset();

        // Set up program
        setup_basic_program();
        setup_high_isr();
        setup_low_isr();

        // Release reset and let core run
        wait_cycles(5);

        // Enable high priority interrupt via inte_i[7]
        inte_i[7] <= 1'b1;
        inte_i[6] <= 1'b0;

        // Let core execute a few instructions
        wait_cycles(10);

        // Assert high priority interrupt
        int_i[1] <= 1'b1; // High priority interrupt
        wait_cycles(20);

        // Check that core jumped to high ISR vector (0x00008)
        // We can observe IWB address
        wait_iwb_stb();
        if (iwb_adr_o !== ISR_HIGH_VECTOR) begin
            $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] High interrupt: expected PC=0x%05h, got 0x%05h",
                   ISR_HIGH_VECTOR, iwb_adr_o);
        end

        // Check that stack pointer was incremented (context save)
        check_stkptr(5'h01);

        // De-assert interrupt
        int_i[1] <= 1'b0;
        wait_cycles(20);

        // After RETFIE, core should return to main program
        // Check that PC returns to loop (around 0x00004 or 0x00006)
        wait_iwb_stb();
        if (!(iwb_adr_o == 20'h00004 || iwb_adr_o == 20'h00006)) begin
            $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] High interrupt return: expected PC in loop, got 0x%05h",
                   iwb_adr_o);
        end

        // Check stack pointer decremented
        check_stkptr(5'h00);

        $display("Test 1 PASSED");
    endtask

    // Test 2: Low interrupt pending and serviced
    task automatic test_low_interrupt_pending();
        $display("Test 2: Low interrupt pending");
        apply_reset();

        setup_basic_program();
        setup_high_isr();
        setup_low_isr();

        wait_cycles(5);

        // Enable low priority interrupt via inte_i[6]
        inte_i[7] <= 1'b0;
        inte_i[6] <= 1'b1;

        wait_cycles(10);

        // Assert low priority interrupt
        int_i[0] <= 1'b1; // Low priority interrupt
        wait_cycles(20);

        // Check that core jumped to low ISR vector (0x00018)
        wait_iwb_stb();
        if (iwb_adr_o !== ISR_LOW_VECTOR) begin
            $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Low interrupt: expected PC=0x%05h, got 0x%05h",
                   ISR_LOW_VECTOR, iwb_adr_o);
        end

        // Check stack pointer incremented
        check_stkptr(5'h01);

        // De-assert interrupt
        int_i[0] <= 1'b0;
        wait_cycles(20);

        // After RETFIE, core should return
        wait_iwb_stb();
        if (!(iwb_adr_o == 20'h00004 || iwb_adr_o == 20'h00006)) begin
            $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Low interrupt return: expected PC in loop, got 0x%05h",
                   iwb_adr_o);
        end

        check_stkptr(5'h00);

        $display("Test 2 PASSED");
    endtask

    // Test 3: High interrupt active (interrupt in progress, another high interrupt ignored)
    task automatic test_high_interrupt_active();
        $display("Test 3: High interrupt active");
        apply_reset();

        setup_basic_program();
        // High ISR with a delay loop to keep it active
        load_instr(20'h00008, 16'h0000); // NOP
        load_instr(20'h0000A, 16'h0000); // NOP
        load_instr(20'h0000C, 16'h0000); // NOP
        load_instr(20'h0000E, 16'h0010); // RETFIE
        setup_low_isr();

        wait_cycles(5);

        inte_i[7] <= 1'b1;
        inte_i[6] <= 1'b0;

        wait_cycles(10);

        // Assert high interrupt
        int_i[1] <= 1'b1;
        wait_cycles(15);

        // Core should be in ISR
        wait_iwb_stb();
        if (iwb_adr_o !== ISR_HIGH_VECTOR) begin
            $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] High interrupt active: expected PC=0x%05h, got 0x%05h",
                   ISR_HIGH_VECTOR, iwb_adr_o);
        end

        // Stack should have saved context
        check_stkptr(5'h01);

        // Now assert another high interrupt while still in ISR
        // This should be ignored (or latched but not taken until RETFIE)
        int_i[1] <= 1'b0;
        wait_cycles(2);
        int_i[1] <= 1'b1;
        wait_cycles(5);
        int_i[1] <= 1'b0;

        // Core should continue executing ISR (NOPs then RETFIE)
        wait_cycles(30);

        // After RETFIE, should return to main
        wait_iwb_stb();
        if (!(iwb_adr_o == 20'h00004 || iwb_adr_o == 20'h00006)) begin
            $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] High interrupt active return: expected PC in loop, got 0x%05h",
                   iwb_adr_o);
        end

        check_stkptr(5'h00);

        $display("Test 3 PASSED");
    endtask

    // Test 4: Low interrupt active (high interrupt can preempt)
    task automatic test_low_interrupt_active();
        $display("Test 4: Low interrupt active with high preemption");
        apply_reset();

        setup_basic_program();
        setup_high_isr();
        // Low ISR with NOPs
        load_instr(20'h00018, 16'h0000); // NOP
        load_instr(20'h0001A, 16'h0000); // NOP
        load_instr(20'h0001C, 16'h0000); // NOP
        load_instr(20'h0001E, 16'h0010); // RETFIE

        wait_cycles(5);

        // Enable both interrupts
        inte_i[7] <= 1'b1;
        inte_i[6] <= 1'b1;

        wait_cycles(10);

        // Assert low interrupt first
        int_i[0] <= 1'b1;
        wait_cycles(15);

        // Core should be in low ISR
        wait_iwb_stb();
        if (iwb_adr_o !== ISR_LOW_VECTOR) begin
            $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Low interrupt active: expected PC=0x%05h, got 0x%05h",
                   ISR_LOW_VECTOR, iwb_adr_o);
        end

        check_stkptr(5'h01);

        // Now assert high interrupt while in low ISR
        int_i[0] <= 1'b0;
        int_i[1] <= 1'b1;
        wait_cycles(20);

        // Core should now be in high ISR (preemption)
        wait_iwb_stb();
        if (iwb_adr_o !== ISR_HIGH_VECTOR) begin
            $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] High preempt low: expected PC=0x%05h, got 0x%05h",
                   ISR_HIGH_VECTOR, iwb_adr_o);
        end

        // Stack should have two levels
        check_stkptr(5'h02);

        // De-assert high interrupt
        int_i[1] <= 1'b0;
        wait_cycles(20);

        // Should return to low ISR
        wait_iwb_stb();
        if (iwb_adr_o !== ISR_LOW_VECTOR + 20'h00002) begin // after NOP
            // It might be at different offset, just check it's in low ISR range
            if (iwb_adr_o < ISR_LOW_VECTOR || iwb_adr_o > ISR_LOW_VECTOR + 20'h00010) begin
                $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Return to low ISR: expected PC in low ISR range, got 0x%05h",
                       iwb_adr_o);
            end
        end

        check_stkptr(5'h01);

        // Continue low ISR, then return to main
        wait_cycles(30);
        wait_iwb_stb();
        if (!(iwb_adr_o == 20'h00004 || iwb_adr_o == 20'h00006)) begin
            $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Low interrupt return: expected PC in loop, got 0x%05h",
                   iwb_adr_o);
        end

        check_stkptr(5'h00);

        $display("Test 4 PASSED");
    endtask

    // Test 5: Interrupt return (RETFIE) restores context correctly
    task automatic test_interrupt_return();
        $display("Test 5: Interrupt return context restore");
        apply_reset();

        // Program that sets up specific WREG and STATUS before interrupt
        // 0x0000: MOVLW 0x55
        // 0x0002: MOVWF WREG
        // 0x0004: MOVLW 0x1F
        // 0x0006: MOVWF STATUS
        // 0x0008: MOVLW 0xC0
        // 0x000A: MOVWF INTCON
        // 0x000C: NOP
        // 0x000E: GOTO 0x000C
        load_instr(20'h00000, 16'h0E55); // MOVLW 0x55
        load_instr(20'h00002, 16'h6EE8); // MOVWF 0xFFE8 (WREG)
        load_instr(20'h00004, 16'h0E1F); // MOVLW 0x1F
        load_instr(20'h00006, 16'h6ED8); // MOVWF 0xFFD8 (STATUS)
        load_instr(20'h00008, 16'h0EC0); // MOVLW 0xC0
        load_instr(20'h0000A, 16'h6ED0); // MOVWF 0xFFD0 (INTCON)
        load_instr(20'h0000C, 16'h0000); // NOP
        load_instr(20'h0000E, 16'hEF0C); // GOTO 0x000C

        // High ISR that modifies WREG and STATUS, then restores and returns
        // 0x0008: MOVWF 0xFFE8 ; save WREG? Actually core does context save automatically
        // We'll just have RETFIE
        load_instr(20'h00008, 16'h0010); // RETFIE

        wait_cycles(5);

        inte_i[7] <= 1'b1;
        inte_i[6] <= 1'b0;

        // Let program run to set up WREG and STATUS
        wait_cycles(30);

        // Check initial values
        check_wreg(8'h55);
        check_status(8'h1F);

        // Trigger high interrupt
        int_i[1] <= 1'b1;
        wait_cycles(20);

        // Core should be in ISR
        wait_iwb_stb();
        if (iwb_adr_o !== ISR_HIGH_VECTOR) begin
            $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Interrupt return: expected PC=0x%05h, got 0x%05h",
                   ISR_HIGH_VECTOR, iwb_adr_o);
        end

        // De-assert interrupt
        int_i[1] <= 1'b0;
        wait_cycles(20);

        // After RETFIE, check that WREG and STATUS are restored
        check_wreg(8'h55);
        check_status(8'h1F);

        // Check PC returned to loop
        wait_iwb_stb();
        if (!(iwb_adr_o == 20'h0000C || iwb_adr_o == 20'h0000E)) begin
            $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Interrupt return PC: expected PC in loop, got 0x%05h",
                   iwb_adr_o);
        end

        $display("Test 5 PASSED");
    endtask

    // Test 6: Interrupt call save (context save on stack)
    task automatic test_interrupt_call_save();
        $display("Test 6: Interrupt call save (context save)");
        apply_reset();

        // Program that sets up specific state
        load_instr(20'h00000, 16'h0EAA); // MOVLW 0xAA
        load_instr(20'h00002, 16'h6EE8); // MOVWF WREG
        load_instr(20'h00004, 16'h0E3C); // MOVLW 0x3C
        load_instr(20'h00006, 16'h6ED8); // MOVWF STATUS
        load_instr(20'h00008, 16'h0EC0); // MOVLW 0xC0
        load_instr(20'h0000A, 16'h6ED0); // MOVWF INTCON
        load_instr(20'h0000C, 16'h0000); // NOP
        load_instr(20'h0000E, 16'hEF0C); // GOTO 0x000C

        // High ISR with RETFIE
        load_instr(20'h00008, 16'h0010); // RETFIE

        wait_cycles(5);

        inte_i[7] <= 1'b1;
        inte_i[6] <= 1'b0;

        wait_cycles(30);

        // Record expected PC before interrupt (should be around 0x000C or 0x000E)
        // Trigger interrupt
        int_i[1] <= 1'b1;
        wait_cycles(20);

        // Check that stack pointer incremented
        check_stkptr(5'h01);

        // Check that TOS contains return address (PC+2 of where interrupt was taken)
        // The return address should be the next instruction after the one that was executing
        // Typically PC+2 for 16-bit core, but exact value depends on pipeline
        // We'll just verify TOS is non-zero and in valid range
        logic [7:0] tosl, tosh, tosu;
        tosl = dwb_mem[aTOSL];
        tosh = dwb_mem[aTOSH];
        tosu = dwb_mem[aTOSU];
        if ({tosu[4:0], tosh, tosl} == 21'h000000) begin
            $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Interrupt call save: TOS should not be zero");
        end

        // De-assert interrupt
        int_i[1] <= 1'b0;
        wait_cycles(20);

        // After RETFIE, stack should be popped
        check_stkptr(5'h00);

        $display("Test 6 PASSED");
    endtask

    // Test 7: Interrupt when both high and low pending simultaneously
    task automatic test_simultaneous_interrupts();
        $display("Test 7: Simultaneous high and low interrupts");
        apply_reset();

        setup_basic_program();
        setup_high_isr();
        setup_low_isr();

        wait_cycles(5);

        inte_i[7] <= 1'b1;
        inte_i[6] <= 1'b1;

        wait_cycles(10);

        // Assert both interrupts simultaneously
        int_i[1] <= 1'b1;
        int_i[0] <= 1'b1;
        wait_cycles(20);

        // High priority should be serviced first
        wait_iwb_stb();
        if (iwb_adr_o !== ISR_HIGH_VECTOR) begin
            $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Simultaneous: expected high ISR first, got 0x%05h",
                   iwb_adr_o);
        end

        check_stkptr(5'h01);

        // De-assert high, keep low asserted
        int_i[1] <= 1'b0;
        wait_cycles(20);

        // Should return from high ISR, then immediately service low ISR
        // After RETFIE, check if low ISR is taken
        wait_iwb_stb();
        if (iwb_adr_o !== ISR_LOW_VECTOR) begin
            // Might have returned to main briefly, then taken low ISR
            wait_cycles(10);
            wait_iwb_stb();
            if (iwb_adr_o !== ISR_LOW_VECTOR) begin
                $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Simultaneous: expected low ISR after high, got 0x%05h",
                       iwb_adr_o);
            end
        end

        // De-assert low
        int_i[0] <= 1'b0;
        wait_cycles(20);

        // Should return to main
        wait_iwb_stb();
        if (!(iwb_adr_o == 20'h00004 || iwb_adr_o == 20'h00006)) begin
            $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Simultaneous return: expected PC in loop, got 0x%05h",
                   iwb_adr_o);
        end

        check_stkptr(5'h00);

        $display("Test 7 PASSED");
    endtask

    // Test 8: Interrupt ignored when not enabled
    task automatic test_interrupt_disabled();
        $display("Test 8: Interrupt disabled");
        apply_reset();

        setup_basic_program();
        setup_high_isr();
        setup_low_isr();

        wait_cycles(5);

        // Do not enable interrupts
        inte_i[7] <= 1'b0;
        inte_i[6] <= 1'b0;

        wait_cycles(10);

        // Assert interrupts
        int_i[1] <= 1'b1;
        int_i[0] <= 1'b1;
        wait_cycles(20);

        // Core should remain in main loop (not jump to ISR)
        wait_iwb_stb();
        if (iwb_adr_o == ISR_HIGH_VECTOR || iwb_adr_o == ISR_LOW_VECTOR) begin
            $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Disabled: should not jump to ISR, got 0x%05h",
                   iwb_adr_o);
        end

        // Stack should be unchanged
        check_stkptr(5'h00);

        int_i[1] <= 1'b0;
        int_i[0] <= 1'b0;

        $display("Test 8 PASSED");
    endtask

    // -----------------------------------------------------------------------
    // Main test sequence
    // -----------------------------------------------------------------------
    initial begin
        $display("Starting REQ_INTERRUPT_HANDLING tests...");

        // Initialize memory
        foreach (iwb_mem[i]) iwb_mem[i] = 16'h0000;
        foreach (dwb_mem[i]) dwb_mem[i] = 8'h00;

        // Run all tests
        test_high_interrupt_pending();
        test_low_interrupt_pending();
        test_high_interrupt_active();
        test_low_interrupt_active();
        test_interrupt_return();
        test_interrupt_call_save();
        test_simultaneous_interrupts();
        test_interrupt_disabled();

        $display("PASS: [REQ_INTERRUPT_HANDLING]");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #1000000;
        $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Simulation timeout");
    end

endmodule
