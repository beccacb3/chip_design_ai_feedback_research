// Testbench for REQ_SLEEP_MODE
// Verifies sleep mode entry, state, and wake-up via interrupts
`timescale 1ns / 1ps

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

    // DUT FSM state parameters (from specification)
    localparam [2:0] FSM_RUN   = 4'h0;
    localparam [2:0] FSM_ISRL  = 4'h1;
    localparam [2:0] FSM_ISRH  = 4'h2;
    localparam [2:0] FSM_SLEEP = 4'h3;

    // Instruction opcodes
    localparam [15:0] SLEEP_INSTR  = 16'h0003;
    localparam [15:0] NOP_INSTR    = 16'h0000;
    localparam [15:0] RETFIE_INSTR = 16'h0010;

    // SFR addresses (from DUT parameters)
    localparam [15:0] aINTCON  = 16'hFFD0;  // Interrupt control register (typical)
    localparam [15:0] aSTATUS  = 16'hFFD8;
    localparam [15:0] aBSR     = 16'hFFE0;
    localparam [15:0] aWREG    = 16'hFFE8;
    localparam [15:0] aPCL     = 16'hFFF9;
    localparam [15:0] aPCLATH  = 16'hFFFA;
    localparam [15:0] aPCLATU  = 16'hFFFB;
    localparam [15:0] aSTKPTR  = 16'hFFFC;
    localparam [15:0] aTOSL    = 16'hFFFD;
    localparam [15:0] aTOSH    = 16'hFFFE;
    localparam [15:0] aTOSU    = 16'hFFFF;

    // Interrupt vector addresses
    localparam [7:0] HIGH_ISR_VECTOR = 8'h08;
    localparam [7:0] LOW_ISR_VECTOR  = 8'h18;

    // Clock period
    localparam CLK_PERIOD = 10;
    localparam HALF_CLK = CLK_PERIOD / 2;

    // DUT instantiation
    ae18_core #(
        .ISIZ(ISIZ),
        .DSIZ(DSIZ),
        .WSIZ(WSIZ)
    ) dut (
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
        .dwb_we_o(dwb_we_o),
        .iwb_dat_i(iwb_dat_i),
        .iwb_ack_i(iwb_ack_i),
        .dwb_dat_i(dwb_dat_i),
        .dwb_ack_i(dwb_ack_i),
        .int_i(int_i),
        .inte_i(inte_i),
        .clk_i(clk_i),
        .rst_i(rst_i)
    );

    // Instruction memory model
    logic [15:0] instr_mem [0:255];
    logic [7:0]  data_mem [0:255];

    // Test control
    integer test_phase;
    logic sleep_detected;
    logic activity_detected;

    // Clock generation
    initial begin
        clk_i = 1'b0;
        forever #HALF_CLK clk_i = ~clk_i;
    end

    // Reset generation
    task automatic apply_reset();
        rst_i = 1'b1;
        repeat(10) @(posedge clk_i);
        rst_i = 1'b0;
        repeat(5) @(posedge clk_i);
    endtask

    // Initialize memory models
    task automatic init_memory();
        integer i;
        for (i = 0; i < 256; i++) begin
            instr_mem[i] = 16'h0000; // NOP
            data_mem[i] = 8'h00;
        end
    endtask

    // Instruction memory response
    always_ff @(posedge clk_i) begin
        if (rst_i) begin
            iwb_ack_i <= 1'b0;
            iwb_dat_i <= 16'h0000;
        end else begin
            if (iwb_stb_o && !iwb_we_o) begin
                // Read from instruction memory
                iwb_dat_i <= instr_mem[iwb_adr_o[7:0]];
                iwb_ack_i <= 1'b1;
            end else if (iwb_stb_o && iwb_we_o) begin
                // Write to instruction memory (for completeness)
                instr_mem[iwb_adr_o[7:0]] <= iwb_dat_o;
                iwb_ack_i <= 1'b1;
            end else begin
                iwb_ack_i <= 1'b0;
            end
        end
    end

    // Data memory response
    always_ff @(posedge clk_i) begin
        if (rst_i) begin
            dwb_ack_i <= 1'b0;
            dwb_dat_i <= 8'h00;
        end else begin
            if (dwb_stb_o && !dwb_we_o) begin
                // Read from data memory
                dwb_dat_i <= data_mem[dwb_adr_o[7:0]];
                dwb_ack_i <= 1'b1;
            end else if (dwb_stb_o && dwb_we_o) begin
                // Write to data memory
                data_mem[dwb_adr_o[7:0]] <= dwb_dat_o;
                dwb_ack_i <= 1'b1;
            end else begin
                dwb_ack_i <= 1'b0;
            end
        end
    end

    // Task to wait for specific number of cycles
    task automatic wait_cycles(input integer n);
        repeat(n) @(posedge clk_i);
    endtask

    // Task to check if core is in sleep mode (no instruction fetch activity)
    task automatic check_sleep_state(input integer duration_cycles, output logic is_sleeping);
        integer i;
        begin
            activity_detected = 1'b0;
            for (i = 0; i < duration_cycles; i++) begin
                @(posedge clk_i);
                if (iwb_stb_o) begin
                    activity_detected = 1'b1;
                end
            end
            is_sleeping = !activity_detected;
        end
    endtask

    // Task to check if core is active (has instruction fetch activity)
    task automatic check_core_active(input integer duration_cycles, output logic is_active);
        integer i;
        begin
            activity_detected = 1'b0;
            for (i = 0; i < duration_cycles; i++) begin
                @(posedge clk_i);
                if (iwb_stb_o) begin
                    activity_detected = 1'b1;
                end
            end
            is_active = activity_detected;
        end
    endtask

    // Task to write to data memory (SFR) via DUT data bus
    task automatic write_sfr(input [15:0] addr, input [7:0] data_val);
        begin
            // Wait for any ongoing bus transaction to complete
            @(negedge clk_i);
            // Pre-load data memory with the value
            data_mem[addr[7:0]] = data_val;
            // The DUT will perform the write when it executes a write instruction
            // We just need to ensure the data is in memory for the DUT to read back
        end
    endtask

    // Task to set up interrupt enable by writing to INTCON SFR
    // The DUT reads inte_i from internal registers; we need to configure
    // the internal interrupt enables through SFR writes.
    // Since we cannot directly control internal registers, we drive inte_i
    // as an external input that the DUT samples.
    task automatic enable_interrupts(input logic high_en, input logic low_en);
        inte_i[7] = high_en;
        inte_i[6] = low_en;
    endtask

    // Task to trigger interrupt
    task automatic trigger_interrupt(input logic high, input logic low);
        int_i[1] = high;
        int_i[0] = low;
    endtask

    // Task to clear interrupts
    task automatic clear_interrupts();
        int_i = 2'b00;
    endtask

    // Task to program ISR at high-priority vector
    task automatic program_high_isr();
        // ISR: NOP, NOP, RETFIE
        instr_mem[HIGH_ISR_VECTOR]     = NOP_INSTR;
        instr_mem[HIGH_ISR_VECTOR + 1] = NOP_INSTR;
        instr_mem[HIGH_ISR_VECTOR + 2] = RETFIE_INSTR;
    endtask

    // Task to program ISR at low-priority vector
    task automatic program_low_isr();
        // ISR: NOP, NOP, RETFIE
        instr_mem[LOW_ISR_VECTOR]     = NOP_INSTR;
        instr_mem[LOW_ISR_VECTOR + 1] = NOP_INSTR;
        instr_mem[LOW_ISR_VECTOR + 2] = RETFIE_INSTR;
    endtask

    // Task to set up sleep sequence at address 0
    task automatic setup_sleep_sequence();
        // Program: NOP, NOP, SLEEP, NOP, NOP (post-wake)
        instr_mem[0] = NOP_INSTR;
        instr_mem[1] = NOP_INSTR;
        instr_mem[2] = SLEEP_INSTR;
        instr_mem[3] = NOP_INSTR;
        instr_mem[4] = NOP_INSTR;
    endtask

    // Main test sequence
    initial begin
        // Initialize
        init_memory();
        int_i = 2'b00;
        inte_i = 2'b00;
        sleep_detected = 1'b0;
        activity_detected = 1'b0;
        test_phase = 0;

        // Apply reset
        apply_reset();

        // ============================================
        // TEST 1: sleep_entered
        // Verify that SLEEP instruction causes core to enter sleep mode
        // ============================================
        $display("[TEST] Starting sleep_entered test");
        test_phase = 1;

        // Set up sleep sequence
        setup_sleep_sequence();

        // Disable interrupts to prevent immediate wake-up
        enable_interrupts(1'b0, 1'b0);
        clear_interrupts();

        // Let core run and execute up to SLEEP
        wait_cycles(50);

        // Now check if core is sleeping (no instruction fetch for several cycles)
        check_sleep_state(20, sleep_detected);

        if (!sleep_detected) begin
            $fatal(1, "FAIL: [REQ_SLEEP_MODE] sleep_entered - Core did not enter sleep mode after SLEEP instruction");
        end
        $display("[PASS] sleep_entered - Core entered sleep mode after SLEEP instruction");

        // ============================================
        // TEST 2: sleep_state
        // Verify that in sleep mode, core stops fetching instructions
        // and watchdog timer is cleared
        // ============================================
        $display("[TEST] Starting sleep_state test");
        test_phase = 2;

        // Core should still be sleeping from previous test
        // Verify no instruction fetch activity for extended period
        check_sleep_state(30, sleep_detected);

        if (!sleep_detected) begin
            $fatal(1, "FAIL: [REQ_SLEEP_MODE] sleep_state - Core showed instruction fetch activity while in sleep mode");
        end
        $display("[PASS] sleep_state - Core stopped fetching instructions in sleep mode");

        // Note: Watchdog timer clearing is an internal behavior.
        // We verify that the core remains in sleep and doesn't reset due to WDT.
        // If WDT were not cleared, it might eventually cause a reset.
        // We check that no reset-like behavior occurs (no unexpected bus activity).

        // ============================================
        // TEST 3: wake_from_sleep_high
        // Verify that a high-priority interrupt wakes the core from sleep
        // ============================================
        $display("[TEST] Starting wake_from_sleep_high test");
        test_phase = 3;

        // Core is currently in sleep mode from previous test
        // Pre-program the high-priority ISR vector BEFORE asserting interrupt
        program_high_isr();

        // Enable high-priority interrupts
        enable_interrupts(1'b1, 1'b0);

        // Wait a few cycles for interrupt enable to be sampled by DUT
        wait_cycles(10);

        // Trigger high-priority interrupt
        trigger_interrupt(1'b1, 1'b0);

        // Wait for core to wake up and service interrupt
        // Allow sufficient time for: wake-up, context save, vector fetch, ISR execution
        wait_cycles(100);

        // Check that core is now active (fetching instructions)
        check_core_active(20, sleep_detected);

        if (!sleep_detected) begin
            $fatal(1, "FAIL: [REQ_SLEEP_MODE] wake_from_sleep_high - Core did not wake from sleep on high-priority interrupt");
        end
        $display("[PASS] wake_from_sleep_high - Core woke from sleep on high-priority interrupt");

        // Clear interrupt and disable
        clear_interrupts();
        enable_interrupts(1'b0, 1'b0);
        wait_cycles(10);

        // ============================================
        // TEST 4: wake_from_sleep_low
        // Verify that a low-priority interrupt wakes the core from sleep
        // ============================================
        $display("[TEST] Starting wake_from_sleep_low test");
        test_phase = 4;

        // Reset and set up a fresh sleep sequence
        apply_reset();
        init_memory();
        setup_sleep_sequence();

        // Pre-program the low-priority ISR vector BEFORE core enters sleep
        program_low_isr();

        // Disable interrupts initially
        enable_interrupts(1'b0, 1'b0);
        clear_interrupts();

        // Let core enter sleep
        wait_cycles(50);

        // Verify sleep state
        check_sleep_state(15, sleep_detected);
        if (!sleep_detected) begin
            $fatal(1, "FAIL: [REQ_SLEEP_MODE] wake_from_sleep_low - Core did not enter sleep mode before low-priority interrupt test");
        end

        // Enable low-priority interrupts
        enable_interrupts(1'b0, 1'b1);

        // Wait a few cycles for interrupt enable to be sampled
        wait_cycles(10);

        // Trigger low-priority interrupt
        trigger_interrupt(1'b0, 1'b1);

        // Wait for core to wake up and service interrupt
        wait_cycles(100);

        // Check that core is now active
        check_core_active(20, sleep_detected);

        if (!sleep_detected) begin
            $fatal(1, "FAIL: [REQ_SLEEP_MODE] wake_from_sleep_low - Core did not wake from sleep on low-priority interrupt");
        end
        $display("[PASS] wake_from_sleep_low - Core woke from sleep on low-priority interrupt");

        // Clear interrupt and disable
        clear_interrupts();
        enable_interrupts(1'b0, 1'b0);
        wait_cycles(10);

        // ============================================
        // Additional corner case: Verify that without interrupt enable,
        // interrupt does not wake the core
        // ============================================
        $display("[TEST] Starting corner case: interrupt without enable");
        test_phase = 5;

        // Reset and set up fresh sleep sequence
        apply_reset();
        init_memory();
        setup_sleep_sequence();

        // Pre-program ISR vectors (should not be reached)
        program_high_isr();
        program_low_isr();

        // Disable all interrupts
        enable_interrupts(1'b0, 1'b0);
        clear_interrupts();

        // Let core enter sleep
        wait_cycles(50);

        // Verify sleep state
        check_sleep_state(15, sleep_detected);
        if (!sleep_detected) begin
            $fatal(1, "FAIL: [REQ_SLEEP_MODE] corner_case - Core did not enter sleep mode");
        end

        // Trigger interrupt without enable
        trigger_interrupt(1'b1, 1'b0);

        // Wait and check that core remains in sleep
        wait_cycles(30);
        check_sleep_state(15, sleep_detected);

        if (!sleep_detected) begin
            $fatal(1, "FAIL: [REQ_SLEEP_MODE] corner_case - Core woke from sleep with interrupt not enabled");
        end
        $display("[PASS] corner_case - Core remained in sleep when interrupt not enabled");

        clear_interrupts();

        // ============================================
        // Additional corner case: Verify that both interrupts enabled,
        // high-priority interrupt takes precedence and wakes core
        // ============================================
        $display("[TEST] Starting corner case: both interrupts enabled, high priority asserted");
        test_phase = 6;

        // Reset and set up fresh sleep sequence
        apply_reset();
        init_memory();
        setup_sleep_sequence();

        // Pre-program both ISR vectors
        program_high_isr();
        program_low_isr();

        // Enable both interrupts
        enable_interrupts(1'b1, 1'b1);
        clear_interrupts();

        // Let core enter sleep
        wait_cycles(50);

        // Verify sleep state
        check_sleep_state(15, sleep_detected);
        if (!sleep_detected) begin
            $fatal(1, "FAIL: [REQ_SLEEP_MODE] corner_case_both - Core did not enter sleep mode");
        end

        // Trigger both interrupts simultaneously
        trigger_interrupt(1'b1, 1'b1);

        // Wait for core to wake up
        wait_cycles(100);

        // Check that core is now active
        check_core_active(20, sleep_detected);

        if (!sleep_detected) begin
            $fatal(1, "FAIL: [REQ_SLEEP_MODE] corner_case_both - Core did not wake from sleep with both interrupts asserted");
        end
        $display("[PASS] corner_case_both - Core woke from sleep with both interrupts asserted");

        // Clear interrupts and disable
        clear_interrupts();
        enable_interrupts(1'b0, 1'b0);

        // ============================================
        // All tests passed
        // ============================================
        $display("PASS: [REQ_SLEEP_MODE]");
        $finish;
    end

    // Timeout watchdog to prevent infinite simulation
    initial begin
        #500000;
        $fatal(1, "FAIL: [REQ_SLEEP_MODE] Simulation timeout - tests did not complete");
    end

endmodule
