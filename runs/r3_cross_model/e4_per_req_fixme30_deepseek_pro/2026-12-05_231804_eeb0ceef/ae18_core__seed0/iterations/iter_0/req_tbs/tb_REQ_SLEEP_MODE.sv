// Testbench for REQ_SLEEP_MODE
// Verifies sleep mode entry, state, and wake-up behavior
module tb_REQ_SLEEP_MODE;

    // DUT parameters
    localparam ISIZ = 20;
    localparam DSIZ = 12;
    localparam WSIZ = 16;

    // DUT signals
    logic clk_i;
    logic rst_i;
    logic [15:0] iwb_dat_i;
    logic iwb_ack_i;
    logic [7:0] dwb_dat_i;
    logic dwb_ack_i;
    logic [1:0] int_i;
    logic [7:6] inte_i;

    logic wb_clk_o;
    logic wb_rst_o;
    logic [ISIZ-1:0] iwb_adr_o;
    logic [15:0] iwb_dat_o;
    logic iwb_stb_o;
    logic iwb_we_o;
    logic [1:0] iwb_sel_o;
    logic [DSIZ-1:0] dwb_adr_o;
    logic [7:0] dwb_dat_o;
    logic dwb_stb_o;
    logic dwb_we_o;

    // DUT instantiation
    ae18_core #(
        .ISIZ(ISIZ),
        .DSIZ(DSIZ),
        .WSIZ(WSIZ)
    ) dut (
        .clk_i(clk_i),
        .rst_i(rst_i),
        .iwb_dat_i(iwb_dat_i),
        .iwb_ack_i(iwb_ack_i),
        .dwb_dat_i(dwb_dat_i),
        .dwb_ack_i(dwb_ack_i),
        .int_i(int_i),
        .inte_i(inte_i),
        .wb_clk_o(wb_clk_o),
        .wb_rst_o(wb_rst_o),
        .iwb_adr_o(iwb_adr_o),
        .iwb_dat_o(iwb_dat_o),
        .iwb_stb_o(iwb_stb_o),
        .iwb_we_o(iwb_we_o),
        .iwb_sel_o(iwb_sel_o),
        .dwb_adr_o(dwb_adr_o),
        .dwb_dat_o(dwb_dat_o),
        .dwb_stb_o(dwb_stb_o),
        .dwb_we_o(dwb_we_o)
    );

    // Clock generation
    localparam CLK_PERIOD = 10;
    initial begin
        clk_i = 1'b0;
        forever #(CLK_PERIOD/2) clk_i = ~clk_i;
    end

    // Instruction memory model
    logic [15:0] instr_mem [0:1023];
    logic [19:0] instr_addr;

    // Data memory model
    logic [7:0] data_mem [0:4095];
    logic [11:0] data_addr;

    // Test control
    integer test_phase;
    integer cycle_count;
    integer sleep_cycle_count;
    integer instr_fetch_count;
    integer prev_instr_fetch_count;
    logic sleep_entered;
    logic sleep_exited;
    logic wdt_cleared;

    // Instruction opcodes (based on DUT parameters)
    localparam [15:0] OP_SLEEP = 16'h0003;  // SLEEP instruction
    localparam [15:0] OP_NOP   = 16'h0000;  // NOP instruction
    localparam [15:0] OP_GOTO  = 16'hEF00;  // GOTO 0x000 (jump to self for loop)

    // Initialize instruction memory with test programs
    task init_instr_mem;
        integer i;
        begin
            for (i = 0; i < 1024; i = i + 1) begin
                instr_mem[i] = 16'h0000;  // NOPs by default
            end
        end
    endtask

    // Initialize data memory
    task init_data_mem;
        integer i;
        begin
            for (i = 0; i < 4096; i = i + 1) begin
                data_mem[i] = 8'h00;
            end
        end
    endtask

    // Instruction memory response
    always_comb begin
        instr_addr = iwb_adr_o[19:1];  // Word address
        if (iwb_stb_o && !iwb_we_o) begin
            iwb_dat_i = instr_mem[instr_addr];
        end else begin
            iwb_dat_i = 16'h0000;
        end
    end

    // Instruction memory acknowledge
    always_ff @(posedge clk_i or posedge rst_i) begin
        if (rst_i) begin
            iwb_ack_i <= 1'b0;
        end else begin
            if (iwb_stb_o && !iwb_ack_i) begin
                iwb_ack_i <= 1'b1;
            end else begin
                iwb_ack_i <= 1'b0;
            end
        end
    end

    // Data memory response
    always_comb begin
        data_addr = dwb_adr_o;
        if (dwb_stb_o && !dwb_we_o) begin
            dwb_dat_i = data_mem[data_addr];
        end else begin
            dwb_dat_i = 8'h00;
        end
    end

    // Data memory write and acknowledge
    always_ff @(posedge clk_i or posedge rst_i) begin
        if (rst_i) begin
            dwb_ack_i <= 1'b0;
        end else begin
            if (dwb_stb_o && !dwb_ack_i) begin
                if (dwb_we_o) begin
                    data_mem[dwb_adr_o] <= dwb_dat_o;
                end
                dwb_ack_i <= 1'b1;
            end else begin
                dwb_ack_i <= 1'b0;
            end
        end
    end

    // Monitor instruction fetches
    always_ff @(posedge clk_i or posedge rst_i) begin
        if (rst_i) begin
            instr_fetch_count <= 0;
            prev_instr_fetch_count <= 0;
        end else begin
            prev_instr_fetch_count <= instr_fetch_count;
            if (iwb_stb_o && !iwb_we_o && iwb_ack_i) begin
                instr_fetch_count <= instr_fetch_count + 1;
            end
        end
    end

    // Main test sequence
    initial begin
        // Initialize
        test_phase = 0;
        cycle_count = 0;
        sleep_cycle_count = 0;
        sleep_entered = 0;
        sleep_exited = 0;
        wdt_cleared = 0;
        int_i = 2'b00;
        inte_i = 2'b11;  // Both interrupts enabled

        init_instr_mem();
        init_data_mem();

        // Apply reset
        rst_i = 1'b1;
        repeat(10) @(posedge clk_i);
        rst_i = 1'b0;
        repeat(5) @(posedge clk_i);

        // ============================================
        // Test 1: sleep_entered - Verify core enters sleep mode via SLEEP instruction
        // ============================================
        $display("=== Test 1: sleep_entered ===");
        test_phase = 1;

        // Program: SLEEP instruction at address 0
        instr_mem[0] = OP_SLEEP;
        // Fill rest with NOPs
        init_instr_mem();
        instr_mem[0] = OP_SLEEP;

        // Clear counters
        instr_fetch_count = 0;
        sleep_entered = 0;

        // Let core run and fetch SLEEP instruction
        repeat(20) @(posedge clk_i);

        // After SLEEP, core should stop fetching instructions
        // Wait several cycles and check that no new instruction fetches occur
        prev_instr_fetch_count = instr_fetch_count;
        repeat(20) @(posedge clk_i);

        if (instr_fetch_count != prev_instr_fetch_count) begin
            $fatal(1, "FAIL: [REQ_SLEEP_MODE] sleep_entered: Core continued fetching instructions after SLEEP. Expected %0d, got %0d",
                   prev_instr_fetch_count, instr_fetch_count);
        end

        $display("PASS: sleep_entered - Core stopped fetching instructions after SLEEP");

        // ============================================
        // Test 2: sleep_state - Verify core remains in sleep state
        // ============================================
        $display("=== Test 2: sleep_state ===");
        test_phase = 2;

        // Core should remain in sleep for extended period with no interrupts
        prev_instr_fetch_count = instr_fetch_count;
        repeat(50) @(posedge clk_i);

        if (instr_fetch_count != prev_instr_fetch_count) begin
            $fatal(1, "FAIL: [REQ_SLEEP_MODE] sleep_state: Core exited sleep without interrupt. Expected %0d fetches, got %0d",
                   prev_instr_fetch_count, instr_fetch_count);
        end

        $display("PASS: sleep_state - Core remained in sleep state without interrupts");

        // ============================================
        // Test 3: wake_from_sleep_high - Wake from sleep on high-priority interrupt
        // ============================================
        $display("=== Test 3: wake_from_sleep_high ===");
        test_phase = 3;

        // Re-initialize and enter sleep
        rst_i = 1'b1;
        repeat(10) @(posedge clk_i);
        rst_i = 1'b0;
        repeat(5) @(posedge clk_i);

        init_instr_mem();
        instr_mem[0] = OP_SLEEP;
        instr_fetch_count = 0;
        int_i = 2'b00;
        inte_i = 2'b11;

        // Let core enter sleep
        repeat(20) @(posedge clk_i);
        prev_instr_fetch_count = instr_fetch_count;

        // Verify in sleep
        repeat(10) @(posedge clk_i);
        if (instr_fetch_count != prev_instr_fetch_count) begin
            $fatal(1, "FAIL: [REQ_SLEEP_MODE] wake_from_sleep_high: Core not in sleep before interrupt test");
        end

        // Assert high-priority interrupt (int_i[1])
        int_i[1] = 1'b1;
        repeat(20) @(posedge clk_i);

        // Check that core resumed fetching instructions
        if (instr_fetch_count <= prev_instr_fetch_count) begin
            $fatal(1, "FAIL: [REQ_SLEEP_MODE] wake_from_sleep_high: Core did not wake from sleep on high-priority interrupt. Fetches before: %0d, after: %0d",
                   prev_instr_fetch_count, instr_fetch_count);
        end

        $display("PASS: wake_from_sleep_high - Core woke from sleep on high-priority interrupt");

        // ============================================
        // Test 4: wake_from_sleep_low - Wake from sleep on low-priority interrupt
        // ============================================
        $display("=== Test 4: wake_from_sleep_low ===");
        test_phase = 4;

        // Re-initialize and enter sleep
        rst_i = 1'b1;
        repeat(10) @(posedge clk_i);
        rst_i = 1'b0;
        repeat(5) @(posedge clk_i);

        init_instr_mem();
        instr_mem[0] = OP_SLEEP;
        instr_fetch_count = 0;
        int_i = 2'b00;
        inte_i = 2'b11;

        // Let core enter sleep
        repeat(20) @(posedge clk_i);
        prev_instr_fetch_count = instr_fetch_count;

        // Verify in sleep
        repeat(10) @(posedge clk_i);
        if (instr_fetch_count != prev_instr_fetch_count) begin
            $fatal(1, "FAIL: [REQ_SLEEP_MODE] wake_from_sleep_low: Core not in sleep before interrupt test");
        end

        // Assert low-priority interrupt (int_i[0])
        int_i[0] = 1'b1;
        repeat(20) @(posedge clk_i);

        // Check that core resumed fetching instructions
        if (instr_fetch_count <= prev_instr_fetch_count) begin
            $fatal(1, "FAIL: [REQ_SLEEP_MODE] wake_from_sleep_low: Core did not wake from sleep on low-priority interrupt. Fetches before: %0d, after: %0d",
                   prev_instr_fetch_count, instr_fetch_count);
        end

        $display("PASS: wake_from_sleep_low - Core woke from sleep on low-priority interrupt");

        // ============================================
        // Test 5: Watchdog timer cleared on sleep entry
        // ============================================
        $display("=== Test 5: wdt_cleared_on_sleep ===");
        test_phase = 5;

        // Re-initialize
        rst_i = 1'b1;
        repeat(10) @(posedge clk_i);
        rst_i = 1'b0;
        repeat(5) @(posedge clk_i);

        init_instr_mem();
        instr_mem[0] = OP_SLEEP;
        instr_fetch_count = 0;
        int_i = 2'b00;
        inte_i = 2'b11;

        // Let core run and enter sleep
        repeat(30) @(posedge clk_i);

        // After sleep entry, watchdog should be cleared
        // We verify this indirectly: if WDT was not cleared, it would eventually
        // trigger a reset. We wait a long time and check that core stays in sleep
        // (no reset activity, no instruction fetches)
        prev_instr_fetch_count = instr_fetch_count;
        repeat(100) @(posedge clk_i);

        if (instr_fetch_count != prev_instr_fetch_count) begin
            $fatal(1, "FAIL: [REQ_SLEEP_MODE] wdt_cleared_on_sleep: Core had unexpected activity after sleep entry (WDT may not have been cleared). Fetches before: %0d, after: %0d",
                   prev_instr_fetch_count, instr_fetch_count);
        end

        $display("PASS: wdt_cleared_on_sleep - No unexpected activity after sleep (WDT appears cleared)");

        // ============================================
        // Test 6: Interrupt disabled - no wake from sleep
        // ============================================
        $display("=== Test 6: interrupt_disabled_no_wake ===");
        test_phase = 6;

        // Re-initialize with interrupts disabled
        rst_i = 1'b1;
        repeat(10) @(posedge clk_i);
        rst_i = 1'b0;
        repeat(5) @(posedge clk_i);

        init_instr_mem();
        instr_mem[0] = OP_SLEEP;
        instr_fetch_count = 0;
        int_i = 2'b00;
        inte_i = 2'b00;  // Both interrupts disabled

        // Let core enter sleep
        repeat(20) @(posedge clk_i);
        prev_instr_fetch_count = instr_fetch_count;

        // Verify in sleep
        repeat(10) @(posedge clk_i);
        if (instr_fetch_count != prev_instr_fetch_count) begin
            $fatal(1, "FAIL: [REQ_SLEEP_MODE] interrupt_disabled_no_wake: Core not in sleep before interrupt test");
        end

        // Assert both interrupts
        int_i = 2'b11;
        repeat(30) @(posedge clk_i);

        // Core should remain in sleep since interrupts are disabled
        if (instr_fetch_count != prev_instr_fetch_count) begin
            $fatal(1, "FAIL: [REQ_SLEEP_MODE] interrupt_disabled_no_wake: Core woke from sleep with interrupts disabled. Fetches before: %0d, after: %0d",
                   prev_instr_fetch_count, instr_fetch_count);
        end

        $display("PASS: interrupt_disabled_no_wake - Core remained in sleep with interrupts disabled");

        // ============================================
        // Test 7: Multiple sleep/wake cycles
        // ============================================
        $display("=== Test 7: multiple_sleep_wake_cycles ===");
        test_phase = 7;

        // Re-initialize
        rst_i = 1'b1;
        repeat(10) @(posedge clk_i);
        rst_i = 1'b0;
        repeat(5) @(posedge clk_i);

        init_instr_mem();
        instr_mem[0] = OP_SLEEP;
        instr_fetch_count = 0;
        int_i = 2'b00;
        inte_i = 2'b11;

        // First sleep/wake cycle
        repeat(20) @(posedge clk_i);
        prev_instr_fetch_count = instr_fetch_count;
        repeat(10) @(posedge clk_i);
        if (instr_fetch_count != prev_instr_fetch_count) begin
            $fatal(1, "FAIL: [REQ_SLEEP_MODE] multiple_sleep_wake_cycles: Core not in sleep (cycle 1)");
        end

        // Wake with high interrupt
        int_i[1] = 1'b1;
        repeat(20) @(posedge clk_i);
        if (instr_fetch_count <= prev_instr_fetch_count) begin
            $fatal(1, "FAIL: [REQ_SLEEP_MODE] multiple_sleep_wake_cycles: Core did not wake (cycle 1)");
        end
        int_i[1] = 1'b0;

        // Let core run and re-enter sleep (SLEEP instruction still at address 0)
        repeat(30) @(posedge clk_i);
        prev_instr_fetch_count = instr_fetch_count;
        repeat(10) @(posedge clk_i);
        if (instr_fetch_count != prev_instr_fetch_count) begin
            $fatal(1, "FAIL: [REQ_SLEEP_MODE] multiple_sleep_wake_cycles: Core not in sleep (cycle 2)");
        end

        // Wake with low interrupt
        int_i[0] = 1'b1;
        repeat(20) @(posedge clk_i);
        if (instr_fetch_count <= prev_instr_fetch_count) begin
            $fatal(1, "FAIL: [REQ_SLEEP_MODE] multiple_sleep_wake_cycles: Core did not wake (cycle 2)");
        end
        int_i[0] = 1'b0;

        $display("PASS: multiple_sleep_wake_cycles - Core successfully completed multiple sleep/wake cycles");

        // ============================================
        // All tests passed
        // ============================================
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_SLEEP_MODE]");
        $finish;
    end

    // Timeout watchdog for testbench
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_SLEEP_MODE] Testbench timeout - simulation did not complete");
    end

endmodule
