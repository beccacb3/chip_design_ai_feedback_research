`timescale 1ns/1ps

module tb_REQ_INSTRUCTION_FETCH;

    // DUT parameters (from specification)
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

    // DUT instantiation
    ae18_core #(
        .ISIZ(ISIZ),
        .DSIZ(DSIZ),
        .WSIZ(WSIZ)
    ) dut (
        .clk_i      (clk_i),
        .rst_i      (rst_i),
        .int_i      (int_i),
        .inte_i     (inte_i),
        .iwb_dat_i  (iwb_dat_i),
        .iwb_ack_i  (iwb_ack_i),
        .dwb_dat_i  (dwb_dat_i),
        .dwb_ack_i  (dwb_ack_i),
        .wb_clk_o   (wb_clk_o),
        .wb_rst_o   (wb_rst_o),
        .iwb_adr_o  (iwb_adr_o),
        .iwb_dat_o  (iwb_dat_o),
        .iwb_stb_o  (iwb_stb_o),
        .iwb_we_o   (iwb_we_o),
        .iwb_sel_o  (iwb_sel_o),
        .dwb_adr_o  (dwb_adr_o),
        .dwb_dat_o  (dwb_dat_o),
        .dwb_stb_o  (dwb_stb_o),
        .dwb_we_o   (dwb_we_o)
    );

    // Clock generation: 10ns period
    always #5 clk_i = ~clk_i;

    // Instruction memory model
    logic [15:0] instr_mem [0:((1<<ISIZ)-1)];

    // Test control
    integer test_phase;
    integer cycle_count;
    integer fetch_count;

    // -----------------------------------------------------------------------
    // Tasks
    // -----------------------------------------------------------------------

    // Apply reset
    task automatic apply_reset();
        rst_i     <= 1'b1;
        int_i     <= 2'b00;
        inte_i    <= 2'b00;
        iwb_dat_i <= 16'h0000;
        iwb_ack_i <= 1'b0;
        dwb_dat_i <= 8'h00;
        dwb_ack_i <= 1'b0;
        repeat(5) @(posedge clk_i);
        rst_i     <= 1'b0;
        repeat(2) @(posedge clk_i);
    endtask

    // Initialize instruction memory with a known pattern
    task automatic init_instr_mem();
        integer i;
        for (i = 0; i < (1<<ISIZ); i++) begin
            instr_mem[i] = 16'h0000;
        end
    endtask

    // Load a 16-bit instruction at a given address
    task automatic load_instr(input [ISIZ-1:0] addr, input [15:0] data);
        instr_mem[addr] = data;
    endtask

    // Check instruction fetch signals and complete Wishbone handshake
    task automatic check_fetch(
        input [ISIZ-1:0] expected_addr,
        input [15:0]     expected_data,
        input string     scenario
    );
        integer wait_cycles;
        // Wait for strobe assertion with timeout
        wait_cycles = 0;
        while (iwb_stb_o !== 1'b1) begin
            @(posedge clk_i);
            wait_cycles = wait_cycles + 1;
            if (wait_cycles > 100) begin
                $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] %s: Timeout waiting for iwb_stb_o assertion", scenario);
            end
        end

        // Check address
        if (iwb_adr_o !== expected_addr) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] %s: Address mismatch. Expected 0x%0h, got 0x%0h",
                   scenario, expected_addr, iwb_adr_o);
        end

        // Check strobe
        if (iwb_stb_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] %s: Strobe not asserted", scenario);
        end

        // Check byte selects (should be 2'b11 for 16-bit instruction fetch)
        if (iwb_sel_o !== 2'b11) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] %s: Byte selects mismatch. Expected 2'b11, got 2'b%0b",
                   scenario, iwb_sel_o);
        end

        // Check write enable is deasserted (read cycle)
        if (iwb_we_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] %s: Write enable asserted during fetch", scenario);
        end

        // Provide response: drive ack and data, hold ack until strobe deasserts
        @(posedge clk_i);
        iwb_ack_i <= 1'b1;
        iwb_dat_i <= expected_data;

        // Wait for strobe deassertion with timeout
        wait_cycles = 0;
        while (iwb_stb_o === 1'b1) begin
            @(posedge clk_i);
            wait_cycles = wait_cycles + 1;
            if (wait_cycles > 100) begin
                $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] %s: Timeout waiting for iwb_stb_o deassertion", scenario);
            end
        end

        // Deassert ack after strobe goes low
        iwb_ack_i <= 1'b0;
        iwb_dat_i <= 16'h0000;
    endtask

    // -----------------------------------------------------------------------
    // Test scenarios
    // -----------------------------------------------------------------------

    // Scenario: fetch_q3 - Normal instruction fetch in Q3 state
    task automatic test_fetch_q3();
        logic [ISIZ-1:0] test_addr;
        logic [15:0]     test_instr;
        string scenario_name;

        scenario_name = "fetch_q3";
        $display("Starting test: %s", scenario_name);

        // Load a NOP-like instruction at address 0
        test_addr  = 20'h00000;
        test_instr = 16'h0000;  // NOP
        load_instr(test_addr, test_instr);

        // Apply reset
        apply_reset();

        // After reset, core should start fetching from address 0
        // The core goes through Q0->Q1->Q2->Q3 states
        // In Q3, it fetches the next instruction
        check_fetch(test_addr, test_instr, scenario_name);

        // After first fetch, PC increments to 2 (16-bit instructions)
        test_addr  = 20'h00002;
        test_instr = 16'h0001;  // Some other instruction
        load_instr(test_addr, test_instr);

        // Check second fetch
        check_fetch(test_addr, test_instr, scenario_name);

        $display("PASS: %s", scenario_name);
    endtask

    // Scenario: fetch_q1 - Instruction fetch in Q1 state (2-word instructions)
    task automatic test_fetch_q1();
        logic [ISIZ-1:0] test_addr;
        logic [15:0]     test_instr;
        string scenario_name;

        scenario_name = "fetch_q1";
        $display("Starting test: %s", scenario_name);

        // Load a 2-word instruction (GOTO)
        // First word at address 0x100
        test_addr  = 20'h00100;
        test_instr = 16'hEF00;  // GOTO 0x000
        load_instr(test_addr, test_instr);
        // Second word at address 0x102
        test_instr = 16'hF000;  // Upper bits of address
        load_instr(test_addr + 20'd2, test_instr);

        // Load initial GOTO instruction at reset vector
        load_instr(20'h00000, 16'hEF00);  // GOTO 0x100
        load_instr(20'h00002, 16'hF001);  // Upper address bits

        // Apply reset
        apply_reset();

        // First fetch: Q3 state fetches first word of GOTO
        check_fetch(20'h00000, 16'hEF00, scenario_name);

        // Second fetch: Q1 state fetches second word of GOTO
        check_fetch(20'h00002, 16'hF001, scenario_name);

        // After GOTO, PC should be at target address
        // Next fetch should be from target address
        check_fetch(20'h00100, 16'hEF00, scenario_name);

        $display("PASS: %s", scenario_name);
    endtask

    // Scenario: fetch_high_isr - Instruction fetch during high-priority interrupt
    task automatic test_fetch_high_isr();
        logic [ISIZ-1:0] test_addr;
        logic [15:0]     test_instr;
        string scenario_name;

        scenario_name = "fetch_high_isr";
        $display("Starting test: %s", scenario_name);

        // High priority interrupt vector is at 0x0008
        test_addr  = 20'h00008;
        test_instr = 16'h0000;  // NOP at ISR
        load_instr(test_addr, test_instr);

        // Load normal instruction at address 0
        test_addr  = 20'h00000;
        test_instr = 16'h0000;  // NOP
        load_instr(test_addr, test_instr);

        // Apply reset
        apply_reset();

        // Let core fetch first instruction normally
        check_fetch(20'h00000, 16'h0000, scenario_name);

        // Now trigger high priority interrupt
        // inte_i[7] enables high priority interrupts
        inte_i[7] <= 1'b1;
        int_i[1]  <= 1'b1;  // High priority interrupt

        // Wait for core to respond to interrupt
        // Core should save context and jump to ISR vector 0x0008
        check_fetch(20'h00008, 16'h0000, scenario_name);

        // Clear interrupt
        int_i[1] <= 1'b0;

        $display("PASS: %s", scenario_name);
    endtask

    // Scenario: fetch_low_isr - Instruction fetch during low-priority interrupt
    task automatic test_fetch_low_isr();
        logic [ISIZ-1:0] test_addr;
        logic [15:0]     test_instr;
        string scenario_name;

        scenario_name = "fetch_low_isr";
        $display("Starting test: %s", scenario_name);

        // Low priority interrupt vector is at 0x0018
        test_addr  = 20'h00018;
        test_instr = 16'h0000;  // NOP at ISR
        load_instr(test_addr, test_instr);

        // Load normal instruction at address 0
        test_addr  = 20'h00000;
        test_instr = 16'h0000;  // NOP
        load_instr(test_addr, test_instr);

        // Apply reset
        apply_reset();

        // Let core fetch first instruction normally
        check_fetch(20'h00000, 16'h0000, scenario_name);

        // Now trigger low priority interrupt
        // inte_i[6] enables low priority interrupts
        inte_i[6] <= 1'b1;
        int_i[0]  <= 1'b1;  // Low priority interrupt

        // Wait for core to respond to interrupt
        // Core should save context and jump to ISR vector 0x0018
        check_fetch(20'h00018, 16'h0000, scenario_name);

        // Clear interrupt
        int_i[0] <= 1'b0;

        $display("PASS: %s", scenario_name);
    endtask

    // Scenario: fetch_table_read - Instruction fetch during table read operation
    task automatic test_fetch_table_read();
        logic [ISIZ-1:0] test_addr;
        logic [15:0]     test_instr;
        string scenario_name;

        scenario_name = "fetch_table_read";
        $display("Starting test: %s", scenario_name);

        // Table read uses TBLPTR registers to address program memory
        // Load table read instruction at address 0
        // TBLRD*+ : 0x0009 (table read with post-increment)
        test_addr  = 20'h00000;
        test_instr = 16'h0009;  // TBLRD*+
        load_instr(test_addr, test_instr);

        // Load data at table pointer address (initially 0x000000)
        // Table pointer is 21 bits, but we only have 20-bit address bus
        test_addr  = 20'h00000;
        test_instr = 16'hABCD;  // Some data in program memory
        load_instr(test_addr, test_instr);

        // Apply reset
        apply_reset();

        // First fetch: normal instruction fetch at address 0
        check_fetch(20'h00000, 16'h0009, scenario_name);

        // After executing TBLRD*+, the core should perform a table read
        // This involves fetching from the address pointed by TBLPTR
        check_fetch(20'h00000, 16'hABCD, scenario_name);

        // After table read, TBLPTR increments, next normal fetch should be at PC+2
        test_addr  = 20'h00002;
        test_instr = 16'h0000;  // Next instruction
        load_instr(test_addr, test_instr);

        check_fetch(test_addr, test_instr, scenario_name);

        $display("PASS: %s", scenario_name);
    endtask

    // -----------------------------------------------------------------------
    // Main test sequence
    // -----------------------------------------------------------------------

    initial begin
        // Initialize
        clk_i     = 1'b0;
        rst_i     = 1'b1;
        int_i     = 2'b00;
        inte_i    = 2'b00;
        iwb_dat_i = 16'h0000;
        iwb_ack_i = 1'b0;
        dwb_dat_i = 8'h00;
        dwb_ack_i = 1'b0;
        test_phase = 0;
        cycle_count = 0;
        fetch_count = 0;

        init_instr_mem();

        // Run test scenarios (each applies its own reset)
        test_fetch_q3();
        test_fetch_q1();
        test_fetch_high_isr();
        test_fetch_low_isr();
        test_fetch_table_read();

        // All tests passed
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_INSTRUCTION_FETCH]");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #1000000;
        $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] Timeout - simulation did not complete");
    end

endmodule
