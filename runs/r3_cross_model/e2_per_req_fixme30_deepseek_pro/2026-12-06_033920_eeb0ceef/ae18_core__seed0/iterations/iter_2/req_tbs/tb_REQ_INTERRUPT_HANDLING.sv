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

    // Special function register addresses (from DUT parameters)
    localparam [15:0] aINTCON  = 16'hFFD0;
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
    localparam [19:0] ISR_LOW_END     = ISR_LOW_VECTOR + 20'h00010;

    // Clock period
    localparam CLK_PERIOD = 10;
    localparam HALF_CLK   = CLK_PERIOD / 2;

    // Memory models
    logic [15:0] iwb_mem [0:(2**ISIZ)-1];
    logic [7:0]  dwb_mem [0:(2**DSIZ)-1];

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
    always @(posedge clk_i or posedge rst_i) begin
        if (rst_i) begin
            iwb_ack_i <= 1'b0;
            iwb_dat_i <= 16'h0000;
        end else begin
            if (iwb_stb_o && !iwb_ack_i) begin
                iwb_ack_i <= 1'b1;
                iwb_dat_i <= iwb_mem[iwb_adr_o[ISIZ-1:1]];
            end else begin
                iwb_ack_i <= 1'b0;
            end
        end
    end

    // -----------------------------------------------------------------------
    // Data memory model (Wishbone slave)
    // -----------------------------------------------------------------------
    always @(posedge clk_i or posedge rst_i) begin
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
    task automatic apply_reset;
        rst_i   <= 1'b1;
        int_i   <= 2'b00;
        inte_i  <= 2'b00;
        repeat(5) @(posedge clk_i);
        rst_i   <= 1'b0;
        repeat(2) @(posedge clk_i);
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
    task automatic wait_iwb_stb;
        while (!iwb_stb_o) @(posedge clk_i);
    endtask

    // Wait until DWB strobe is asserted
    task automatic wait_dwb_stb;
        while (!dwb_stb_o) @(posedge clk_i);
    endtask

    // Read a data memory location
    task automatic read_dwb(input [DSIZ-1:0] addr, output [7:0] data);
        data = dwb_mem[addr];
    endtask

    // Check that PC matches expected value
    task automatic check_pc(input [19:0] expected_pc);
        logic [7:0] pcl, pclath, pclatu;
        logic [19:0] actual_pc;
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
    task automatic setup_basic_program;
        load_instr(20'h00000, 16'h0EC0); // MOVLW 0xC0
        load_instr(20'h00002, 16'h6ED0); // MOVWF 0xFFD0 (INTCON)
        load_instr(20'h00004, 16'h0000); // NOP
        load_instr(20'h00006, 16'hEF04); // GOTO 0x0004
        load_instr(20'h00008, 16'h0000); // ISR High vector (placeholder)
        load_instr(20'h0000A, 16'h0000);
        load_instr(20'h00018, 16'h0000); // ISR Low vector (placeholder)
        load_instr(20'h0001A, 16'h0000);
    endtask

    // Set up ISR at high vector
    task automatic setup_high_isr;
        load_instr(20'h00008, 16'h0010); // RETFIE
    endtask

    // Set up ISR at low vector
    task automatic setup_low_isr;
        load_instr(20'h00018, 16'h0010); // RETFIE
    endtask

    // -----------------------------------------------------------------------
    // Test scenarios
    // -----------------------------------------------------------------------

    // Test 1: High interrupt pending and serviced
    task automatic test_high_interrupt_pending;
        $display("Test 1: High interrupt pending");
        apply_reset();

        setup_basic_program();
        setup_high_isr();
        setup_low_isr();

        wait_cycles(5);

        inte_i[7] <= 1'b1;
        inte_i[6] <= 1'b0;

        wait_cycles(10);

        int_i[1] <= 1'b1;
        wait_cycles(20);

        wait_iwb_stb();
        if (iwb_adr_o !== ISR_HIGH_VECTOR) begin
            $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] High interrupt: expected PC=0x%05h, got 0x%05h",
                   ISR_HIGH_VECTOR, iwb_adr_o);
        end

        check_stkptr(5'h01);

        int_i[1] <= 1'b0;
        wait_cycles(20);

        wait_iwb_stb();
        if (!(iwb_adr_o == 20'h00004 || iwb_adr_o == 20'h00006)) begin
            $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] High interrupt return: expected PC in loop, got 0x%05h",
                   iwb_adr_o);
        end

        check_stkptr(5'h00);

        $display("Test 1 PASSED");
    endtask

    // Test 2: Low interrupt pending and serviced
    task automatic test_low_interrupt_pending;
        $display("Test 2: Low interrupt pending");
        apply_reset();

        setup_basic_program();
        setup_high_isr();
        setup_low_isr();

        wait_cycles(5);

        inte_i[7] <= 1'b0;
        inte_i[6] <= 1'b1;

        wait_cycles(10);

        int_i[0] <= 1'b1;
        wait_cycles(20);

        wait_iwb_stb();
        if (iwb_adr_o !== ISR_LOW_VECTOR) begin
            $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Low interrupt: expected PC=0x%05h, got 0x%05h",
                   ISR_LOW_VECTOR, iwb_adr_o);
        end

        check_stkptr(5'h01);

        int_i[0] <= 1'b0;
        wait_cycles(20);

        wait_iwb_stb();
        if (!(iwb_adr_o == 20'h00004 || iwb_adr_o == 20'h00006)) begin
            $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Low interrupt return: expected PC in loop, got 0x%05h",
                   iwb_adr_o);
        end

        check_stkptr(5'h00);

        $display("Test 2 PASSED");
    endtask

    // Test 3: High interrupt active (interrupt in progress, another high interrupt ignored)
    task automatic test_high_interrupt_active;
        $display("Test 3: High interrupt active");
        apply_reset();

        setup_basic_program();
        load_instr(20'h00008, 16'h0000); // NOP
        load_instr(20'h0000A, 16'h0000); // NOP
        load_instr(20'h0000C, 16'h0000); // NOP
        load_instr(20'h0000E, 16'h0010); // RETFIE
        setup_low_isr();

        wait_cycles(5);

        inte_i[7] <= 1'b1;
        inte_i[6] <= 1'b0;

        wait_cycles(10);

        int_i[1] <= 1'b1;
        wait_cycles(15);

        wait_iwb_stb();
        if (iwb_adr_o !== ISR_HIGH_VECTOR) begin
            $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] High interrupt active: expected PC=0x%05h, got 0x%05h",
                   ISR_HIGH_VECTOR, iwb_adr_o);
        end

        check_stkptr(5'h01);

        int_i[1] <= 1'b0;
        wait_cycles(2);
        int_i[1] <= 1'b1;
        wait_cycles(5);
        int_i[1] <= 1'b0;

        wait_cycles(30);

        wait_iwb_stb();
        if (!(iwb_adr_o == 20'h00004 || iwb_adr_o == 20'h00006)) begin
            $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] High interrupt active return: expected PC in loop, got 0x%05h",
                   iwb_adr_o);
        end

        check_stkptr(5'h00);

        $display("Test 3 PASSED");
    endtask

    // Test 4: Low interrupt active (high interrupt can preempt)
    task automatic test_low_interrupt_active;
        $display("Test 4: Low interrupt active with high preemption");
        apply_reset();

        setup_basic_program();
        setup_high_isr();
        load_instr(20'h00018, 16'h0000); // NOP
        load_instr(20'h0001A, 16'h0000); // NOP
        load_instr(20'h0001C, 16'h0000); // NOP
        load_instr(20'h0001E, 16'h0010); // RETFIE

        wait_cycles(5);

        inte_i[7] <= 1'b1;
        inte_i[6] <= 1'b1;

        wait_cycles(10);

        int_i[0] <= 1'b1;
        wait_cycles(15);

        wait_iwb_stb();
        if (iwb_adr_o !== ISR_LOW_VECTOR) begin
            $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Low interrupt active: expected PC=0x%05h, got 0x%05h",
                   ISR_LOW_VECTOR, iwb_adr_o);
        end

        check_stkptr(5'h01);

        int_i[0] <= 1'b0;
        int_i[1] <= 1'b1;
        wait_cycles(20);

        wait_iwb_stb();
        if (iwb_adr_o !== ISR_HIGH_VECTOR) begin
            $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] High preempt low: expected PC=0x%05h, got 0x%05h",
                   ISR_HIGH_VECTOR, iwb_adr_o);
        end

        check_stkptr(5'h02);

        int_i[1] <= 1'b0;
        wait_cycles(20);

        wait_iwb_stb();
        if (iwb_adr_o < ISR_LOW_VECTOR || iwb_adr_o > ISR_LOW_END) begin
            $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Return to low ISR: expected PC in low ISR range, got 0x%05h",
                   iwb_adr_o);
        end

        check_stkptr(5'h01);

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
    task automatic test_interrupt_return;
        $display("Test 5: Interrupt return context restore");
        apply_reset();

        load_instr(20'h00000, 16'h0E55); // MOVLW 0x55
        load_instr(20'h00002, 16'h6EE8); // MOVWF 0xFFE8 (WREG)
        load_instr(20'h00004, 16'h0E1F); // MOVLW 0x1F
        load_instr(20'h00006, 16'h6ED8); // MOVWF 0xFFD8 (STATUS)
        load_instr(20'h00008, 16'h0EC0); // MOVLW 0xC0
        load_instr(20'h0000A, 16'h6ED0); // MOVWF 0xFFD0 (INTCON)
        load_instr(20'h0000C, 16'h0000); // NOP
        load_instr(20'h0000E, 16'hEF0C); // GOTO 0x000C

        load_instr(20'h00008, 16'h0010); // RETFIE at high ISR vector

        wait_cycles(5);

        inte_i[7] <= 1'b1;
        inte_i[6] <= 1'b0;

        wait_cycles(30);

        check_wreg(8'h55);
        check_status(8'h1F);

        int_i[1] <= 1'b1;
        wait_cycles(20);

        wait_iwb_stb();
        if (iwb_adr_o !== ISR_HIGH_VECTOR) begin
            $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Interrupt return: expected PC=0x%05h, got 0x%05h",
                   ISR_HIGH_VECTOR, iwb_adr_o);
        end

        int_i[1] <= 1'b0;
        wait_cycles(20);

        check_wreg(8'h55);
        check_status(8'h1F);

        wait_iwb_stb();
        if (!(iwb_adr_o == 20'h0000C || iwb_adr_o == 20'h0000E)) begin
            $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Interrupt return PC: expected PC in loop, got 0x%05h",
                   iwb_adr_o);
        end

        $display("Test 5 PASSED");
    endtask

    // Test 6: Interrupt call save (context save on stack)
    task automatic test_interrupt_call_save;
        $display("Test 6: Interrupt call save (context save)");
        apply_reset();

        load_instr(20'h00000, 16'h0EAA); // MOVLW 0xAA
        load_instr(20'h00002, 16'h6EE8); // MOVWF WREG
        load_instr(20'h00004, 16'h0E3C); // MOVLW 0x3C
        load_instr(20'h00006, 16'h6ED8); // MOVWF STATUS
        load_instr(20'h00008, 16'h0EC0); // MOVLW 0xC0
        load_instr(20'h0000A, 16'h6ED0); // MOVWF INTCON
        load_instr(20'h0000C, 16'h0000); // NOP
        load_instr(20'h0000E, 16'hEF0C); // GOTO 0x000C

        load_instr(20'h00008, 16'h0010); // RETFIE

        wait_cycles(5);

        inte_i[7] <= 1'b1;
        inte_i[6] <= 1'b0;

        wait_cycles(30);

        int_i[1] <= 1'b1;
        wait_cycles(20);

        check_stkptr(5'h01);

        logic [7:0] tosl, tosh, tosu;
        tosl = dwb_mem[aTOSL];
        tosh = dwb_mem[aTOSH];
        tosu = dwb_mem[aTOSU];
        if ({tosu[4:0], tosh, tosl} == 21'h000000) begin
            $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Interrupt call save: TOS should not be zero");
        end

        int_i[1] <= 1'b0;
        wait_cycles(20);

        check_stkptr(5'h00);

        $display("Test 6 PASSED");
    endtask

    // Test 7: Interrupt when both high and low pending simultaneously
    task automatic test_simultaneous_interrupts;
        $display("Test 7: Simultaneous high and low interrupts");
        apply_reset();

        setup_basic_program();
        setup_high_isr();
        setup_low_isr();

        wait_cycles(5);

        inte_i[7] <= 1'b1;
        inte_i[6] <= 1'b1;

        wait_cycles(10);

        int_i[1] <= 1'b1;
        int_i[0] <= 1'b1;
        wait_cycles(20);

        wait_iwb_stb();
        if (iwb_adr_o !== ISR_HIGH_VECTOR) begin
            $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Simultaneous: expected high ISR first, got 0x%05h",
                   iwb_adr_o);
        end

        check_stkptr(5'h01);

        int_i[1] <= 1'b0;
        wait_cycles(20);

        wait_iwb_stb();
        if (iwb_adr_o !== ISR_LOW_VECTOR) begin
            wait_cycles(10);
            wait_iwb_stb();
            if (iwb_adr_o !== ISR_LOW_VECTOR) begin
                $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Simultaneous: expected low ISR after high, got 0x%05h",
                       iwb_adr_o);
            end
        end

        int_i[0] <= 1'b0;
        wait_cycles(20);

        wait_iwb_stb();
        if (!(iwb_adr_o == 20'h00004 || iwb_adr_o == 20'h00006)) begin
            $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Simultaneous return: expected PC in loop, got 0x%05h",
                   iwb_adr_o);
        end

        check_stkptr(5'h00);

        $display("Test 7 PASSED");
    endtask

    // Test 8: Interrupt ignored when not enabled
    task automatic test_interrupt_disabled;
        $display("Test 8: Interrupt disabled");
        apply_reset();

        setup_basic_program();
        setup_high_isr();
        setup_low_isr();

        wait_cycles(5);

        inte_i[7] <= 1'b0;
        inte_i[6] <= 1'b0;

        wait_cycles(10);

        int_i[1] <= 1'b1;
        int_i[0] <= 1'b1;
        wait_cycles(20);

        wait_iwb_stb();
        if (iwb_adr_o == ISR_HIGH_VECTOR || iwb_adr_o == ISR_LOW_VECTOR) begin
            $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Disabled: should not jump to ISR, got 0x%05h",
                   iwb_adr_o);
        end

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
