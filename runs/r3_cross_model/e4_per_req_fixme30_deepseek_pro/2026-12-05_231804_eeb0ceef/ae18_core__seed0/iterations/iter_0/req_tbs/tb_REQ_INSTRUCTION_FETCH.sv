`timescale 1ns / 1ps

module tb_REQ_INSTRUCTION_FETCH;

    // DUT parameters (matching defaults from specification)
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

    // Clock generation: 10ns period
    always #5 clk_i = ~clk_i;

    // Instruction memory model
    logic [15:0] instr_mem [0:((1<<ISIZ)-1)];

    // Expected state tracking
    logic [ISIZ-1:0] exp_pc;
    logic [15:0]     exp_romlat;
    logic [15:0]     exp_ireg;
    logic            exp_fetch_active;

    // Interrupt vector addresses (from typical PIC18 behavior)
    localparam [ISIZ-1:0] RESET_VECTOR = 20'h00000;
    localparam [ISIZ-1:0] HIGH_ISR_VECTOR = 20'h00008;
    localparam [ISIZ-1:0] LOW_ISR_VECTOR  = 20'h00018;

    // Test control
    integer test_phase;
    integer cycle_count;
    integer error_count;

    // -----------------------------------------------------------------------
    // Tasks
    // -----------------------------------------------------------------------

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

    // Apply reset sequence
    task automatic apply_reset();
        rst_i <= 1'b1;
        int_i <= 2'b00;
        inte_i <= 2'b00;
        iwb_dat_i <= 16'h0000;
        iwb_ack_i <= 1'b0;
        dwb_dat_i <= 8'h00;
        dwb_ack_i <= 1'b0;
        repeat(5) @(posedge clk_i);
        rst_i <= 1'b0;
        repeat(2) @(posedge clk_i);
    endtask

    // Drive instruction memory response
    task automatic drive_instr_resp(input [15:0] data, input int delay_cycles = 0);
        iwb_ack_i <= 1'b0;
        repeat(delay_cycles) @(posedge clk_i);
        iwb_dat_i <= data;
        iwb_ack_i <= 1'b1;
        @(posedge clk_i);
        iwb_ack_i <= 1'b0;
        iwb_dat_i <= 16'h0000;
    endtask

    // Wait for instruction fetch strobe and return address
    task automatic wait_for_fetch_strobe(output logic [ISIZ-1:0] addr);
        // Wait until iwb_stb_o is asserted
        while (iwb_stb_o !== 1'b1) begin
            @(posedge clk_i);
        end
        addr = iwb_adr_o;
    endtask

    // Check that iwb_sel_o is 2'b11 (full 16-bit access)
    task automatic check_sel();
        if (iwb_sel_o !== 2'b11) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] iwb_sel_o expected 2'b11, got %b at time %t", iwb_sel_o, $time);
        end
    endtask

    // Check that iwb_we_o is 0 (read operation)
    task automatic check_we();
        if (iwb_we_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] iwb_we_o expected 0, got %b at time %t", iwb_we_o, $time);
        end
    endtask

    // Check that iwb_stb_o is asserted
    task automatic check_stb();
        if (iwb_stb_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] iwb_stb_o expected 1, got %b at time %t", iwb_stb_o, $time);
        end
    endtask

    // -----------------------------------------------------------------------
    // Test scenarios
    // -----------------------------------------------------------------------

    // Scenario: fetch_q3 - Normal instruction fetch in Q3 state
    task automatic test_fetch_q3();
        logic [ISIZ-1:0] fetch_addr;
        logic [15:0]     expected_instr;
        integer i;

        $display("[TEST] fetch_q3: Normal instruction fetch sequence");

        // Load a sequence of instructions starting at address 0
        for (i = 0; i < 10; i++) begin
            load_instr(i, 16'hA000 + i);  // Unique pattern per address
        end

        apply_reset();

        // After reset, PC should be at RESET_VECTOR (0x00000)
        // The core will fetch from address 0
        // We expect multiple fetch cycles in Q3 state

        for (i = 0; i < 5; i++) begin
            // Wait for fetch strobe
            wait_for_fetch_strobe(fetch_addr);
            check_stb();
            check_we();
            check_sel();

            // Verify address matches expected PC
            if (fetch_addr !== exp_pc) begin
                $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_q3: Expected fetch address %h, got %h at time %t",
                       exp_pc, fetch_addr, $time);
            end

            // Drive the instruction data
            expected_instr = instr_mem[fetch_addr];
            drive_instr_resp(expected_instr, 0);

            // After ack, the instruction should be latched into pipeline
            // Wait one cycle for latching
            @(posedge clk_i);

            // Update expected PC (increment by 1 for normal flow)
            exp_pc = exp_pc + 1;
        end

        $display("[PASS] fetch_q3: Normal instruction fetch sequence verified");
    endtask

    // Scenario: fetch_q1 - Instruction fetch in Q1 state (after branch/jump)
    task automatic test_fetch_q1();
        logic [ISIZ-1:0] fetch_addr;
        logic [15:0]     expected_instr;

        $display("[TEST] fetch_q1: Instruction fetch after branch (Q1 state)");

        // Load a GOTO instruction at address 0 that jumps to address 0x100
        // GOTO opcode: 0xEF00 | (addr[19:0])
        // For address 0x100: 0xEF00 | 0x0100 = 0xEF00 | 0x0100 = 0xEF00 + 0x0100 = 0xF000? No.
        // GOTO instruction format: 1110 1111 kkkk kkkk (lower 8 bits of address)
        //                         1111 0kkk kkkk kkkk (upper 12 bits)
        // Actually PIC18 GOTO is two words: first word 0xEF00 | (addr[7:0]), second word 0xF000 | (addr[19:8])
        // Let's use a simpler approach: load a NOP at 0, then a GOTO at 1,2
        // But we need to observe Q1 fetch. Let's load a CALL or GOTO.
        // For simplicity, load a BRA (relative branch) at address 0
        // BRA opcode: 0xD000 | (offset[10:0]) - but offset is signed 11-bit
        // Let's use a GOTO at address 0 and 1
        // GOTO 0x100:
        //   Word 0: 0xEF00 (lower 8 bits of address 0x100 = 0x00)
        //   Word 1: 0xF001 (upper 12 bits: 0x001)
        load_instr(20'h00000, 16'hEF00);  // GOTO lower
        load_instr(20'h00001, 16'hF001);  // GOTO upper (address 0x100)
        load_instr(20'h00100, 16'hA100);  // Target instruction at 0x100

        apply_reset();

        // First fetch: address 0 (GOTO lower)
        wait_for_fetch_strobe(fetch_addr);
        check_stb();
        check_we();
        check_sel();
        if (fetch_addr !== 20'h00000) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_q1: Expected first fetch at 0x00000, got %h", fetch_addr);
        end
        expected_instr = instr_mem[fetch_addr];
        drive_instr_resp(expected_instr, 0);
        @(posedge clk_i);

        // Second fetch: address 1 (GOTO upper) - this should be Q1 state fetch
        wait_for_fetch_strobe(fetch_addr);
        check_stb();
        check_we();
        check_sel();
        if (fetch_addr !== 20'h00001) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_q1: Expected second fetch at 0x00001, got %h", fetch_addr);
        end
        expected_instr = instr_mem[fetch_addr];
        drive_instr_resp(expected_instr, 0);
        @(posedge clk_i);

        // Third fetch: should be at target address 0x100 (Q1 state after GOTO)
        wait_for_fetch_strobe(fetch_addr);
        check_stb();
        check_we();
        check_sel();
        if (fetch_addr !== 20'h00100) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_q1: Expected target fetch at 0x00100, got %h", fetch_addr);
        end
        expected_instr = instr_mem[fetch_addr];
        drive_instr_resp(expected_instr, 0);
        @(posedge clk_i);

        $display("[PASS] fetch_q1: Instruction fetch after branch verified");
    endtask

    // Scenario: fetch_high_isr - High priority interrupt vector fetch
    task automatic test_fetch_high_isr();
        logic [ISIZ-1:0] fetch_addr;
        logic [15:0]     expected_instr;

        $display("[TEST] fetch_high_isr: High priority ISR vector fetch");

        // Load instructions at reset vector and high ISR vector
        load_instr(RESET_VECTOR, 16'h0000);     // NOP
        load_instr(RESET_VECTOR+1, 16'h0000);   // NOP
        load_instr(HIGH_ISR_VECTOR, 16'hBEEF);  // Unique pattern at ISR

        apply_reset();

        // Let core run a few cycles, then assert high priority interrupt
        // First, let it fetch a couple of instructions normally
        for (int i = 0; i < 3; i++) begin
            wait_for_fetch_strobe(fetch_addr);
            expected_instr = instr_mem[fetch_addr];
            drive_instr_resp(expected_instr, 0);
            @(posedge clk_i);
        end

        // Now assert high priority interrupt (int_i[1] is high priority)
        // Also enable interrupts via inte_i
        inte_i <= 2'b11;  // Enable both high and low interrupts
        int_i <= 2'b10;   // Assert high priority interrupt
        repeat(2) @(posedge clk_i);

        // The core should now fetch from HIGH_ISR_VECTOR (0x00008)
        // Wait for the next fetch strobe
        wait_for_fetch_strobe(fetch_addr);
        check_stb();
        check_we();
        check_sel();

        if (fetch_addr !== HIGH_ISR_VECTOR) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_high_isr: Expected fetch at high ISR vector %h, got %h",
                   HIGH_ISR_VECTOR, fetch_addr);
        end

        expected_instr = instr_mem[fetch_addr];
        drive_instr_resp(expected_instr, 0);
        @(posedge clk_i);

        // Clear interrupt
        int_i <= 2'b00;
        inte_i <= 2'b00;

        $display("[PASS] fetch_high_isr: High priority ISR vector fetch verified");
    endtask

    // Scenario: fetch_low_isr - Low priority interrupt vector fetch
    task automatic test_fetch_low_isr();
        logic [ISIZ-1:0] fetch_addr;
        logic [15:0]     expected_instr;

        $display("[TEST] fetch_low_isr: Low priority ISR vector fetch");

        // Load instructions at reset vector and low ISR vector
        load_instr(RESET_VECTOR, 16'h0000);     // NOP
        load_instr(RESET_VECTOR+1, 16'h0000);   // NOP
        load_instr(LOW_ISR_VECTOR, 16'hCAFE);   // Unique pattern at low ISR

        apply_reset();

        // Let core run a few cycles
        for (int i = 0; i < 3; i++) begin
            wait_for_fetch_strobe(fetch_addr);
            expected_instr = instr_mem[fetch_addr];
            drive_instr_resp(expected_instr, 0);
            @(posedge clk_i);
        end

        // Assert low priority interrupt (int_i[0] is low priority)
        inte_i <= 2'b11;  // Enable interrupts
        int_i <= 2'b01;   // Assert low priority interrupt
        repeat(2) @(posedge clk_i);

        // The core should now fetch from LOW_ISR_VECTOR (0x00018)
        wait_for_fetch_strobe(fetch_addr);
        check_stb();
        check_we();
        check_sel();

        if (fetch_addr !== LOW_ISR_VECTOR) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_low_isr: Expected fetch at low ISR vector %h, got %h",
                   LOW_ISR_VECTOR, fetch_addr);
        end

        expected_instr = instr_mem[fetch_addr];
        drive_instr_resp(expected_instr, 0);
        @(posedge clk_i);

        // Clear interrupt
        int_i <= 2'b00;
        inte_i <= 2'b00;

        $display("[PASS] fetch_low_isr: Low priority ISR vector fetch verified");
    endtask

    // Scenario: fetch_table_read - Table read instruction fetch sequence
    task automatic test_fetch_table_read();
        logic [ISIZ-1:0] fetch_addr;
        logic [15:0]     expected_instr;

        $display("[TEST] fetch_table_read: Table read instruction fetch");

        // Table read uses TBLRD instruction which is 0x0008
        // But we need to set up table pointer first
        // Let's load a sequence that includes table read operations
        // TBLRD*+ : 0x0009 (Table Read with post-increment)
        // We'll load this at address 0 and observe the fetch

        load_instr(20'h00000, 16'h0009);  // TBLRD*+
        load_instr(20'h00001, 16'h0000);  // NOP
        load_instr(20'h00002, 16'h0000);  // NOP

        apply_reset();

        // Fetch the TBLRD instruction
        wait_for_fetch_strobe(fetch_addr);
        check_stb();
        check_we();
        check_sel();

        if (fetch_addr !== 20'h00000) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_table_read: Expected fetch at 0x00000, got %h", fetch_addr);
        end

        expected_instr = instr_mem[fetch_addr];
        if (expected_instr !== 16'h0009) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_table_read: Instruction memory mismatch");
        end
        drive_instr_resp(expected_instr, 0);
        @(posedge clk_i);

        // The table read operation may cause additional memory accesses
        // but the instruction fetch itself should continue normally
        // Fetch next instruction
        wait_for_fetch_strobe(fetch_addr);
        check_stb();
        check_we();
        check_sel();

        if (fetch_addr !== 20'h00001) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_table_read: Expected next fetch at 0x00001, got %h", fetch_addr);
        end

        expected_instr = instr_mem[fetch_addr];
        drive_instr_resp(expected_instr, 0);
        @(posedge clk_i);

        $display("[PASS] fetch_table_read: Table read instruction fetch verified");
    endtask

    // -----------------------------------------------------------------------
    // Main test sequence
    // -----------------------------------------------------------------------

    initial begin
        // Initialize
        clk_i = 1'b0;
        rst_i = 1'b1;
        int_i = 2'b00;
        inte_i = 2'b00;
        iwb_dat_i = 16'h0000;
        iwb_ack_i = 1'b0;
        dwb_dat_i = 8'h00;
        dwb_ack_i = 1'b0;
        exp_pc = RESET_VECTOR;
        error_count = 0;

        init_instr_mem();

        $display("============================================================");
        $display("Starting REQ_INSTRUCTION_FETCH testbench");
        $display("============================================================");

        // Run all test scenarios
        test_fetch_q3();
        test_fetch_q1();
        test_fetch_high_isr();
        test_fetch_low_isr();
        test_fetch_table_read();

        // All tests passed
        $display("============================================================");
        $display("PASS: [REQ_INSTRUCTION_FETCH]");
        $display("ALL TESTS PASSED");
        $display("============================================================");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #1000000;
        $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] Simulation timeout - tests did not complete");
    end

endmodule
