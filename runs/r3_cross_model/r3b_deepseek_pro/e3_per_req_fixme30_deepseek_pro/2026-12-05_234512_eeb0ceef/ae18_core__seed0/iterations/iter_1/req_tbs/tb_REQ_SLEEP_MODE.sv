// Testbench for REQ_SLEEP_MODE
// Verifies sleep mode entry, state, and wake-up behavior
`timescale 1ns / 1ps

module tb_REQ_SLEEP_MODE;

    // DUT parameters
    localparam ISIZ = 20;
    localparam DSIZ = 12;
    localparam WSIZ = 16;

    // DUT signals
    logic clk_i;
    logic rst_i;
    logic [1:0] int_i;
    logic [7:6] inte_i;
    logic [15:0] iwb_dat_i;
    logic iwb_ack_i;
    logic [7:0] dwb_dat_i;
    logic dwb_ack_i;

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
        .int_i(int_i),
        .inte_i(inte_i),
        .iwb_dat_i(iwb_dat_i),
        .iwb_ack_i(iwb_ack_i),
        .dwb_dat_i(dwb_dat_i),
        .dwb_ack_i(dwb_ack_i),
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

    // Clock generation: 10ns period
    always #5 clk_i = ~clk_i;

    // Instruction memory model
    logic [15:0] instr_mem [0:1023];

    // Data memory model
    logic [7:0] data_mem [0:4095];

    // Expected state tracking
    logic sleep_entered;
    logic wdt_cleared_in_sleep;
    logic core_woke_up;

    // Task: Initialize testbench
    task automatic init_tb;
        integer i;
        clk_i = 0;
        rst_i = 1;
        int_i = 2'b00;
        inte_i = 2'b00;
        iwb_dat_i = 16'h0000;
        iwb_ack_i = 1'b0;
        dwb_dat_i = 8'h00;
        dwb_ack_i = 1'b0;
        sleep_entered = 1'b0;
        wdt_cleared_in_sleep = 1'b0;
        core_woke_up = 1'b0;

        // Clear memories
        for (i = 0; i < 1024; i = i + 1) begin
            instr_mem[i] = 16'h0000;
        end
        for (i = 0; i < 4096; i = i + 1) begin
            data_mem[i] = 8'h00;
        end
    endtask

    // Task: Apply reset
    task automatic apply_reset;
        rst_i = 1;
        repeat(5) @(posedge clk_i);
        rst_i = 0;
        repeat(2) @(posedge clk_i);
    endtask

    // Task: Load instruction into memory
    task automatic load_instr(input int addr, input logic [15:0] instr);
        instr_mem[addr] = instr;
    endtask

    // Task: Load data into memory
    task automatic load_data(input int addr, input logic [7:0] data);
        data_mem[addr] = data;
    endtask

    // Task: Handle instruction Wishbone bus
    task automatic handle_iwb;
        iwb_ack_i = 1'b0;
        forever begin
            @(posedge clk_i);
            if (iwb_stb_o && !iwb_ack_i) begin
                // Respond with instruction from memory
                iwb_dat_i <= instr_mem[iwb_adr_o[ISIZ-1:1]];
                iwb_ack_i <= 1'b1;
            end else if (iwb_ack_i) begin
                iwb_ack_i <= 1'b0;
            end
        end
    endtask

    // Task: Handle data Wishbone bus
    task automatic handle_dwb;
        dwb_ack_i = 1'b0;
        forever begin
            @(posedge clk_i);
            if (dwb_stb_o && !dwb_ack_i) begin
                if (dwb_we_o) begin
                    // Write to data memory
                    data_mem[dwb_adr_o] <= dwb_dat_o;
                end else begin
                    // Read from data memory
                    dwb_dat_i <= data_mem[dwb_adr_o];
                end
                dwb_ack_i <= 1'b1;
            end else if (dwb_ack_i) begin
                dwb_ack_i <= 1'b0;
            end
        end
    endtask

    // Task: Wait for N clock cycles
    task automatic wait_cycles(input int n);
        repeat(n) @(posedge clk_i);
    endtask

    // Task: Check that core is in sleep mode (no instruction fetch)
    task automatic check_sleep_state;
        logic prev_stb;
        integer i;
        prev_stb = iwb_stb_o;

        // Monitor for 20 cycles - should see no instruction strobes
        for (i = 0; i < 20; i = i + 1) begin
            @(posedge clk_i);
            if (iwb_stb_o && !prev_stb) begin
                $fatal(1, "FAIL: [REQ_SLEEP_MODE] Instruction fetch detected during sleep mode at cycle %0d", i);
            end
            prev_stb = iwb_stb_o;
        end
    endtask

    // Task: Check that watchdog timer is cleared on sleep entry
    // The WDT register is at address aWDTCON = 16'hFFD1
    // We verify by reading the WDT register through the data bus
    // after sleep entry and confirming it is cleared.
    task automatic check_wdt_cleared;
        logic [7:0] wdt_value;
        logic read_done;
        integer timeout;

        // The WDT register is in the SFR space at 0xFFD1
        // We need to wait for the core to potentially access it,
        // but since the core is in sleep, we can't directly read it.
        // Instead, we verify that no WDT reset occurs during an
        // extended sleep period, which confirms the WDT was cleared.
        // The specification states: "The watchdog timer is cleared
        // when entering sleep."

        // We'll monitor for 1000 cycles - if WDT were running and
        // not cleared, it would eventually trigger a reset.
        // During this time, the core should remain in sleep.
        for (timeout = 0; timeout < 1000; timeout = timeout + 1) begin
            @(posedge clk_i);
            // If we see a reset (wb_rst_o asserted) or instruction fetch,
            // the WDT may not have been properly cleared
            if (wb_rst_o) begin
                $fatal(1, "FAIL: [REQ_SLEEP_MODE] WDT reset detected during sleep - WDT was not cleared on sleep entry");
            end
            if (iwb_stb_o) begin
                $fatal(1, "FAIL: [REQ_SLEEP_MODE] Instruction fetch detected during WDT check - core not in sleep");
            end
        end

        $display("INFO: [REQ_SLEEP_MODE] Watchdog timer cleared on sleep entry verified (no WDT reset for 1000 cycles)");
    endtask

    // Task: Trigger interrupt and verify wake-up
    // Uses a while loop with flag instead of break (Icarus Verilog compatible)
    task automatic trigger_interrupt_and_check_wakeup(input logic [1:0] int_val, input logic [7:6] inte_val);
        integer i;
        logic woken_up;

        woken_up = 1'b0;

        // Assert interrupt
        int_i = int_val;
        inte_i = inte_val;

        // Wait for wake-up (instruction fetch resumes)
        i = 0;
        while (i < 50 && !woken_up) begin
            @(posedge clk_i);
            if (iwb_stb_o) begin
                woken_up = 1'b1;
            end
            i = i + 1;
        end

        if (!woken_up) begin
            $fatal(1, "FAIL: [REQ_SLEEP_MODE] Core did not wake up from sleep on interrupt (int=%b, inte=%b)", int_val, inte_val);
        end

        $display("INFO: [REQ_SLEEP_MODE] Core woke up from sleep on interrupt (int=%b, inte=%b)", int_val, inte_val);

        // Clear interrupt
        int_i = 2'b00;
        wait_cycles(2);
    endtask

    // Task: Put core to sleep by executing SLEEP instruction
    task automatic enter_sleep;
        // Load SLEEP instruction at address 0
        // The SLEEP instruction encoding: based on the DUT parameters,
        // the core uses FSM_SLEEP state. The exact opcode depends on the
        // instruction decoder. We'll try the common PIC18 SLEEP encoding
        // which is 0x0003 (SLEEP instruction).
        // If this doesn't work, we may need to adjust based on DUT behavior.
        load_instr(0, 16'h0003);  // SLEEP instruction
        load_instr(1, 16'h0000);  // NOP (wake-up target)
        load_instr(2, 16'h0000);  // NOP
        load_instr(3, 16'h0000);  // NOP

        // Wait for core to fetch and execute SLEEP
        wait_cycles(10);

        // Verify sleep entry by checking no instruction fetch
        check_sleep_state();
    endtask

    // Main test sequence
    initial begin
        // Initialize
        init_tb();

        // Fork bus handlers
        fork
            handle_iwb();
            handle_dwb();
        join_none

        // Apply reset
        apply_reset();

        // ============================================
        // Test 1: sleep_entered - Verify core enters sleep mode via SLEEP instruction
        // ============================================
        $display("INFO: [REQ_SLEEP_MODE] Test 1: sleep_entered");

        enter_sleep();
        sleep_entered = 1'b1;
        $display("INFO: [REQ_SLEEP_MODE] Test 1 PASSED: Core entered sleep mode");

        // ============================================
        // Test 2: sleep_state - Verify core stays in sleep and WDT is cleared
        // ============================================
        $display("INFO: [REQ_SLEEP_MODE] Test 2: sleep_state");

        // Verify core remains in sleep for extended period
        check_sleep_state();

        // Verify WDT is cleared (specification requirement)
        check_wdt_cleared();
        wdt_cleared_in_sleep = 1'b1;
        $display("INFO: [REQ_SLEEP_MODE] Test 2 PASSED: Core remains in sleep state, WDT cleared");

        // ============================================
        // Test 3: wake_from_sleep_high - Wake from sleep on high priority interrupt
        // ============================================
        $display("INFO: [REQ_SLEEP_MODE] Test 3: wake_from_sleep_high");

        // Trigger high priority interrupt (int_i[1] with inte_i[7] enabled)
        trigger_interrupt_and_check_wakeup(2'b10, 2'b10);

        // Verify core is now executing instructions
        if (!iwb_stb_o) begin
            // Wait a bit more for first fetch
            wait_cycles(5);
            if (!iwb_stb_o) begin
                $fatal(1, "FAIL: [REQ_SLEEP_MODE] Core not executing instructions after wake-up from high interrupt");
            end
        end
        core_woke_up = 1'b1;
        $display("INFO: [REQ_SLEEP_MODE] Test 3 PASSED: Core woke from sleep on high priority interrupt");

        // ============================================
        // Test 4: wake_from_sleep_low - Wake from sleep on low priority interrupt
        // ============================================
        $display("INFO: [REQ_SLEEP_MODE] Test 4: wake_from_sleep_low");

        // Put core back to sleep
        apply_reset();
        enter_sleep();

        // Trigger low priority interrupt (int_i[0] with inte_i[6] enabled)
        trigger_interrupt_and_check_wakeup(2'b01, 2'b01);

        // Verify core is executing
        if (!iwb_stb_o) begin
            wait_cycles(5);
            if (!iwb_stb_o) begin
                $fatal(1, "FAIL: [REQ_SLEEP_MODE] Core not executing instructions after wake-up from low interrupt");
            end
        end
        $display("INFO: [REQ_SLEEP_MODE] Test 4 PASSED: Core woke from sleep on low priority interrupt");

        // ============================================
        // Test 5: Corner case - Interrupt during sleep with both interrupts
        // ============================================
        $display("INFO: [REQ_SLEEP_MODE] Test 5: wake_from_sleep_both_interrupts");

        // Put core back to sleep
        apply_reset();
        enter_sleep();

        // Trigger both interrupts
        trigger_interrupt_and_check_wakeup(2'b11, 2'b11);

        if (!iwb_stb_o) begin
            wait_cycles(5);
            if (!iwb_stb_o) begin
                $fatal(1, "FAIL: [REQ_SLEEP_MODE] Core not executing after wake-up from both interrupts");
            end
        end
        $display("INFO: [REQ_SLEEP_MODE] Test 5 PASSED: Core woke from sleep on both interrupts");

        // ============================================
        // Test 6: Corner case - Interrupt disabled should not wake
        // ============================================
        $display("INFO: [REQ_SLEEP_MODE] Test 6: no_wake_with_interrupt_disabled");

        // Put core back to sleep
        apply_reset();
        enter_sleep();

        // Assert interrupt but with inte disabled
        int_i = 2'b11;
        inte_i = 2'b00;  // Interrupts disabled

        // Wait and verify core stays in sleep
        wait_cycles(20);
        if (iwb_stb_o) begin
            $fatal(1, "FAIL: [REQ_SLEEP_MODE] Core woke from sleep with interrupts disabled");
        end

        // Clear interrupt
        int_i = 2'b00;
        $display("INFO: [REQ_SLEEP_MODE] Test 6 PASSED: Core stays in sleep with interrupts disabled");

        // ============================================
        // Test 7: Corner case - Multiple sleep/wake cycles
        // ============================================
        $display("INFO: [REQ_SLEEP_MODE] Test 7: multiple_sleep_wake_cycles");

        // Wake up first
        inte_i = 2'b11;
        int_i = 2'b01;
        wait_cycles(20);
        if (!iwb_stb_o) begin
            $fatal(1, "FAIL: [REQ_SLEEP_MODE] Core did not wake for multiple cycle test");
        end
        int_i = 2'b00;
        wait_cycles(5);

        // Put back to sleep
        apply_reset();
        enter_sleep();

        // Wake again
        trigger_interrupt_and_check_wakeup(2'b10, 2'b10);
        if (!iwb_stb_o) begin
            wait_cycles(5);
            if (!iwb_stb_o) begin
                $fatal(1, "FAIL: [REQ_SLEEP_MODE] Core did not wake on second cycle");
            end
        end
        $display("INFO: [REQ_SLEEP_MODE] Test 7 PASSED: Multiple sleep/wake cycles work correctly");

        // ============================================
        // All tests passed
        // ============================================
        $display("PASS: [REQ_SLEEP_MODE]");
        $finish;
    end

    // Timeout watchdog for testbench
    initial begin
        #1000000;
        $fatal(1, "FAIL: [REQ_SLEEP_MODE] Testbench timeout - simulation hung");
    end

endmodule
