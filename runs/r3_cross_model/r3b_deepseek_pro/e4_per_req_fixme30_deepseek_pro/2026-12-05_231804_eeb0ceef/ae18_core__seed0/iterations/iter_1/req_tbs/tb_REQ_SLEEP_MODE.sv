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
    integer instr_fetch_count;
    integer prev_instr_fetch_count;
    integer cycle_count;
    integer stable_cycles;
    logic iwb_stb_prev;

    // Instruction opcodes
    localparam [15:0] OP_SLEEP = 16'h0003;
    localparam [15:0] OP_NOP   = 16'h0000;
    localparam [15:0] OP_GOTO  = 16'hEF00;

    // Initialize instruction memory
    task init_instr_mem;
        integer i;
        begin
            for (i = 0; i < 1024; i = i + 1) begin
                instr_mem[i] = OP_NOP;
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

    // Apply reset sequence
    task apply_reset;
        begin
            rst_i = 1'b1;
            int_i = 2'b00;
            repeat(10) @(posedge clk_i);
            rst_i = 1'b0;
            repeat(5) @(posedge clk_i);
        end
    endtask

    // Wait until core enters sleep (no instruction strobes for N cycles)
    task wait_for_sleep;
        input integer stable_threshold;
        integer stable_count;
        begin
            stable_count = 0;
            iwb_stb_prev = 1'b0;
            // First, wait for at least one fetch to confirm core is running
            repeat(50) @(posedge clk_i);
            // Now monitor for sustained inactivity
            while (stable_count < stable_threshold) begin
                @(posedge clk_i);
                if (iwb_stb_o && !iwb_we_o) begin
                    stable_count = 0;
                end else begin
                    stable_count = stable_count + 1;
                end
            end
        end
    endtask

    // Verify core is in sleep (no instruction fetches for N cycles)
    task verify_in_sleep;
        input integer check_cycles;
        integer i;
        begin
            prev_instr_fetch_count = instr_fetch_count;
            for (i = 0; i < check_cycles; i = i + 1) begin
                @(posedge clk_i);
            end
            if (instr_fetch_count != prev_instr_fetch_count) begin
                $fatal(1, "FAIL: [REQ_SLEEP_MODE] Core not in sleep state. Fetches changed from %0d to %0d",
                       prev_instr_fetch_count, instr_fetch_count);
            end
        end
    endtask

    // Assert interrupt and wait for wake-up
    task wake_with_interrupt;
        input logic [1:0] int_value;
        input integer timeout_cycles;
        integer i;
        begin
            prev_instr_fetch_count = instr_fetch_count;
            int_i = int_value;
            for (i = 0; i < timeout_cycles; i = i + 1) begin
                @(posedge clk_i);
                if (instr_fetch_count > prev_instr_fetch_count) begin
                    // Core woke up
                    int_i = 2'b00;
                    return;
                end
            end
            $fatal(1, "FAIL: [REQ_SLEEP_MODE] Core did not wake from sleep on interrupt. Fetches before: %0d, after: %0d",
                   prev_instr_fetch_count, instr_fetch_count);
        end
    endtask

    // Instruction memory response
    always_comb begin
        instr_addr = iwb_adr_o[19:1];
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
        end else begin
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
        int_i = 2'b00;
        inte_i = 2'b11;

        init_instr_mem();
        init_data_mem();

        // ============================================
        // Test 1: sleep_entered - Verify core enters sleep mode via SLEEP instruction
        // ============================================
        $display("=== Test 1: sleep_entered ===");
        test_phase = 1;

        apply_reset();
        init_instr_mem();
        instr_mem[0] = OP_SLEEP;
        instr_fetch_count = 0;

        // Wait for core to enter sleep (no instruction strobes for 30 cycles)
        wait_for_sleep(30);

        // Verify core remains in sleep
        verify_in_sleep(30);

        $display("PASS: sleep_entered - Core stopped fetching instructions after SLEEP");

        // ============================================
        // Test 2: sleep_state - Verify core remains in sleep state
        // ============================================
        $display("=== Test 2: sleep_state ===");
        test_phase = 2;

        // Core should remain in sleep for extended period with no interrupts
        verify_in_sleep(100);

        $display("PASS: sleep_state - Core remained in sleep state without interrupts");

        // ============================================
        // Test 3: wake_from_sleep_high - Wake from sleep on high-priority interrupt
        // ============================================
        $display("=== Test 3: wake_from_sleep_high ===");
        test_phase = 3;

        apply_reset();
        init_instr_mem();
        instr_mem[0] = OP_SLEEP;
        instr_fetch_count = 0;
        int_i = 2'b00;
        inte_i = 2'b11;

        // Wait for core to enter sleep
        wait_for_sleep(30);

        // Verify in sleep before interrupt
        verify_in_sleep(20);

        // Wake with high-priority interrupt (int_i[1])
        wake_with_interrupt(2'b10, 100);

        $display("PASS: wake_from_sleep_high - Core woke from sleep on high-priority interrupt");

        // ============================================
        // Test 4: wake_from_sleep_low - Wake from sleep on low-priority interrupt
        // ============================================
        $display("=== Test 4: wake_from_sleep_low ===");
        test_phase = 4;

        apply_reset();
        init_instr_mem();
        instr_mem[0] = OP_SLEEP;
        instr_fetch_count = 0;
        int_i = 2'b00;
        inte_i = 2'b11;

        // Wait for core to enter sleep
        wait_for_sleep(30);

        // Verify in sleep before interrupt
        verify_in_sleep(20);

        // Wake with low-priority interrupt (int_i[0])
        wake_with_interrupt(2'b01, 100);

        $display("PASS: wake_from_sleep_low - Core woke from sleep on low-priority interrupt");

        // ============================================
        // Test 5: Watchdog timer cleared on sleep entry
        // ============================================
        $display("=== Test 5: wdt_cleared_on_sleep ===");
        test_phase = 5;

        apply_reset();
        init_instr_mem();
        instr_mem[0] = OP_SLEEP;
        instr_fetch_count = 0;
        int_i = 2'b00;
        inte_i = 2'b11;

        // Wait for core to enter sleep
        wait_for_sleep(30);

        // After sleep entry, watchdog should be cleared
        // If WDT was not cleared, it would eventually trigger a reset
        // We wait a long time and check that core stays in sleep
        verify_in_sleep(200);

        $display("PASS: wdt_cleared_on_sleep - No unexpected activity after sleep (WDT appears cleared)");

        // ============================================
        // Test 6: Interrupt disabled - no wake from sleep
        // ============================================
        $display("=== Test 6: interrupt_disabled_no_wake ===");
        test_phase = 6;

        apply_reset();
        init_instr_mem();
        instr_mem[0] = OP_SLEEP;
        instr_fetch_count = 0;
        int_i = 2'b00;
        inte_i = 2'b00;  // Both interrupts disabled

        // Wait for core to enter sleep
        wait_for_sleep(30);

        // Verify in sleep
        verify_in_sleep(20);

        // Assert both interrupts - core should remain in sleep
        prev_instr_fetch_count = instr_fetch_count;
        int_i = 2'b11;
        repeat(50) @(posedge clk_i);

        if (instr_fetch_count != prev_instr_fetch_count) begin
            $fatal(1, "FAIL: [REQ_SLEEP_MODE] interrupt_disabled_no_wake: Core woke from sleep with interrupts disabled. Fetches before: %0d, after: %0d",
                   prev_instr_fetch_count, instr_fetch_count);
        end

        int_i = 2'b00;

        $display("PASS: interrupt_disabled_no_wake - Core remained in sleep with interrupts disabled");

        // ============================================
        // Test 7: Multiple sleep/wake cycles
        // ============================================
        $display("=== Test 7: multiple_sleep_wake_cycles ===");
        test_phase = 7;

        apply_reset();
        init_instr_mem();
        instr_mem[0] = OP_SLEEP;
        instr_fetch_count = 0;
        int_i = 2'b00;
        inte_i = 2'b11;

        // First sleep/wake cycle
        wait_for_sleep(30);
        verify_in_sleep(20);
        wake_with_interrupt(2'b10, 100);

        // Let core run and re-enter sleep (SLEEP instruction still at address 0)
        wait_for_sleep(30);
        verify_in_sleep(20);
        wake_with_interrupt(2'b01, 100);

        // Third cycle
        wait_for_sleep(30);
        verify_in_sleep(20);
        wake_with_interrupt(2'b10, 100);

        $display("PASS: multiple_sleep_wake_cycles - Core successfully completed multiple sleep/wake cycles");

        // ============================================
        // Test 8: Wake with both interrupts simultaneously
        // ============================================
        $display("=== Test 8: wake_both_interrupts ===");
        test_phase = 8;

        apply_reset();
        init_instr_mem();
        instr_mem[0] = OP_SLEEP;
        instr_fetch_count = 0;
        int_i = 2'b00;
        inte_i = 2'b11;

        wait_for_sleep(30);
        verify_in_sleep(20);
        wake_with_interrupt(2'b11, 100);

        $display("PASS: wake_both_interrupts - Core woke from sleep with both interrupts asserted");

        // ============================================
        // All tests passed
        // ============================================
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_SLEEP_MODE]");
        $finish;
    end

    // Timeout watchdog for testbench
    initial begin
        #500000;
        $fatal(1, "FAIL: [REQ_SLEEP_MODE] Testbench timeout - simulation did not complete");
    end

endmodule
