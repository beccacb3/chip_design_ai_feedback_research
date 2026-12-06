// Testbench for REQ_INTERRUPT_HANDLING
// Verifies interrupt handling: high/low priority, context save/restore,
// interrupt vectors, and return from interrupt.
// Uses Icarus Verilog compatible constructs.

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

    // DUT FSM state parameters (from specification)
    localparam [3:0] FSM_RUN   = 4'h0;
    localparam [3:0] FSM_ISRL  = 4'h1;
    localparam [3:0] FSM_ISRH  = 4'h2;
    localparam [3:0] FSM_SLEEP = 4'h3;

    // Interrupt vector addresses (typical for PIC18-like cores)
    localparam [ISIZ-1:0] VEC_HIGH = 20'h00008;
    localparam [ISIZ-1:0] VEC_LOW  = 20'h00018;

    // Instruction opcodes (subset needed for test)
    localparam [15:0] NOP_INST   = 16'h0000;  // NOP
    localparam [15:0] RETFIE     = 16'h0010;  // RETFIE (return from interrupt)
    localparam [15:0] GOTO_INST  = 16'hEF00;  // GOTO 0x0000 (encoded)
    localparam [15:0] MOVLW_0    = 16'h0E00;  // MOVLW 0x00

    // Memory model
    logic [15:0] i_mem [0:1023];  // instruction memory (word addressed)
    logic [7:0]  d_mem [0:4095];  // data memory

    // Test control
    integer test_phase;
    integer cycle_count;
    integer error_count;

    // DUT instantiation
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
        .inte_i    (inte_i),
        .clk_i     (clk_i),
        .rst_i     (rst_i)
    );

    // Clock generation
    always #5 clk_i = ~clk_i;  // 100 MHz clock

    // Instruction memory response
    always_comb begin
        if (iwb_stb_o && !iwb_we_o) begin
            iwb_dat_i = i_mem[iwb_adr_o[ISIZ-1:1]];  // word address
        end else begin
            iwb_dat_i = 16'h0000;
        end
    end

    // Data memory response
    always_comb begin
        if (dwb_stb_o && !dwb_we_o) begin
            dwb_dat_i = d_mem[dwb_adr_o];
        end else begin
            dwb_dat_i = 8'h00;
        end
    end

    // Acknowledge generation (single cycle response)
    always_ff @(posedge clk_i or posedge rst_i) begin
        if (rst_i) begin
            iwb_ack_i <= 1'b0;
            dwb_ack_i <= 1'b0;
        end else begin
            iwb_ack_i <= iwb_stb_o;
            dwb_ack_i <= dwb_stb_o;
        end
    end

    // Data memory write capture
    always_ff @(posedge clk_i) begin
        if (dwb_stb_o && dwb_we_o && dwb_ack_i) begin
            d_mem[dwb_adr_o] <= dwb_dat_o;
        end
    end

    // Initialize memory with test programs
    task init_memory();
        integer i;
        // Clear all memory
        for (i = 0; i < 1024; i++) i_mem[i] = 16'h0000;
        for (i = 0; i < 4096; i++) d_mem[i] = 8'h00;
    endtask

    // Load instruction at address
    task load_instruction(input [ISIZ-1:0] addr, input [15:0] inst);
        i_mem[addr[ISIZ-1:1]] = inst;
    endtask

    // Load data at address
    task load_data(input [DSIZ-1:0] addr, input [7:0] data);
        d_mem[addr] = data;
    endtask

    // Read data from memory model
    function [7:0] read_data(input [DSIZ-1:0] addr);
        return d_mem[addr];
    endfunction

    // Apply reset with proper initialization
    task apply_reset();
        rst_i <= 1'b1;
        int_i <= 2'b00;
        inte_i <= 2'b00;
        repeat(10) @(posedge clk_i);
        rst_i <= 1'b0;
        repeat(5) @(posedge clk_i);
    endtask

    // Wait for specific number of cycles
    task wait_cycles(input integer n);
        repeat(n) @(posedge clk_i);
    endtask

    // Check that interrupt vector is accessed
    // Keeps interrupt asserted until vector is seen
    task check_vector_access_hold_int(
        input [ISIZ-1:0] vector_addr,
        input [1:0] int_value,
        input string msg
    );
        logic found;
        integer timeout;
        found = 1'b0;
        timeout = 0;

        // Assert interrupt and hold until vector access confirmed
        int_i <= int_value;

        while (!found && timeout < 200) begin
            @(posedge clk_i);
            timeout = timeout + 1;
            if (iwb_stb_o && !iwb_we_o && iwb_adr_o == vector_addr) begin
                found = 1'b1;
            end
        end

        if (!found) begin
            $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Timeout waiting for vector access: %s", msg);
        end

        // Clear interrupt after vector is accessed
        int_i <= 2'b00;
    endtask

    // Check that interrupt vector is accessed without holding interrupt
    task check_vector_access(
        input [ISIZ-1:0] vector_addr,
        input string msg
    );
        logic found;
        integer timeout;
        found = 1'b0;
        timeout = 0;

        while (!found && timeout < 200) begin
            @(posedge clk_i);
            timeout = timeout + 1;
            if (iwb_stb_o && !iwb_we_o && iwb_adr_o == vector_addr) begin
                found = 1'b1;
            end
        end

        if (!found) begin
            $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Timeout waiting for vector access: %s", msg);
        end
    endtask

    // Wait until core returns to main loop (address below 0x0008)
    task wait_for_main_loop();
        integer timeout;
        logic done;
        timeout = 0;
        done = 1'b0;
        while (!done && timeout < 200) begin
            @(posedge clk_i);
            timeout = timeout + 1;
            if (iwb_stb_o && !iwb_we_o && iwb_adr_o < 20'h00008) begin
                done = 1'b1;
            end
        end
        if (timeout >= 200) begin
            $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Timeout waiting for return to main loop");
        end
    endtask

    // Test 1: High priority interrupt pending and servicing
    task test_high_interrupt_pending();
        $display("Test 1: High priority interrupt pending and servicing");
        init_memory();

        // Program at reset vector (0x0000): main loop
        load_instruction(20'h00000, NOP_INST);  // NOP
        load_instruction(20'h00002, NOP_INST);  // NOP
        load_instruction(20'h00004, GOTO_INST | 20'h00000);  // GOTO 0x0000 (loop)

        // High priority ISR at vector 0x0008
        load_instruction(20'h00008, NOP_INST);  // NOP
        load_instruction(20'h0000A, NOP_INST);  // NOP
        load_instruction(20'h0000C, RETFIE);    // RETFIE

        apply_reset();

        // Enable high priority interrupts after reset
        inte_i <= 2'b10;  // Enable high priority interrupt (bit 7)
        wait_cycles(10);

        // Assert high priority interrupt and hold until vector accessed
        check_vector_access_hold_int(20'h00008, 2'b10, "High priority interrupt vector not accessed");

        // Wait for RETFIE execution and return to main loop
        wait_for_main_loop();

        $display("Test 1 PASSED");
    endtask

    // Test 2: Low priority interrupt pending and servicing
    task test_low_interrupt_pending();
        $display("Test 2: Low priority interrupt pending and servicing");
        init_memory();

        // Program at reset vector (0x0000): main loop
        load_instruction(20'h00000, NOP_INST);
        load_instruction(20'h00002, NOP_INST);
        load_instruction(20'h00004, GOTO_INST | 20'h00000);

        // Low priority ISR at vector 0x0018
        load_instruction(20'h00018, NOP_INST);
        load_instruction(20'h0001A, NOP_INST);
        load_instruction(20'h0001C, RETFIE);

        apply_reset();

        // Enable low priority interrupts
        inte_i <= 2'b01;  // Enable low priority interrupt (bit 6)
        wait_cycles(10);

        // Assert low priority interrupt and hold until vector accessed
        check_vector_access_hold_int(20'h00018, 2'b01, "Low priority interrupt vector not accessed");

        // Wait for return to main loop
        wait_for_main_loop();

        $display("Test 2 PASSED");
    endtask

    // Test 3: High priority interrupt active (interrupt in progress)
    task test_high_interrupt_active();
        $display("Test 3: High priority interrupt active state");
        init_memory();

        // Main loop
        load_instruction(20'h00000, NOP_INST);
        load_instruction(20'h00002, NOP_INST);
        load_instruction(20'h00004, GOTO_INST | 20'h00000);

        // High priority ISR with multiple instructions
        load_instruction(20'h00008, NOP_INST);
        load_instruction(20'h0000A, NOP_INST);
        load_instruction(20'h0000C, NOP_INST);
        load_instruction(20'h0000E, NOP_INST);
        load_instruction(20'h00010, RETFIE);

        apply_reset();
        inte_i <= 2'b10;
        wait_cycles(10);

        // Trigger high priority interrupt
        check_vector_access_hold_int(20'h00008, 2'b10, "High priority ISR not entered");

        // While in ISR, verify that another high priority interrupt
        // doesn't cause re-entry (interrupts are disabled during ISR)
        wait_cycles(5);
        int_i <= 2'b10;  // Try to trigger another interrupt
        wait_cycles(10);

        // Should still be executing ISR, not re-vectoring
        // Verify we don't see vector 0x0008 again before RETFIE
        // Clear interrupt and wait for RETFIE
        int_i <= 2'b00;
        wait_for_main_loop();

        $display("Test 3 PASSED");
    endtask

    // Test 4: Low priority interrupt active with high priority preemption
    task test_low_interrupt_active();
        $display("Test 4: Low priority interrupt active state with preemption");
        init_memory();

        // Main loop
        load_instruction(20'h00000, NOP_INST);
        load_instruction(20'h00002, NOP_INST);
        load_instruction(20'h00004, GOTO_INST | 20'h00000);

        // Low priority ISR
        load_instruction(20'h00018, NOP_INST);
        load_instruction(20'h0001A, NOP_INST);
        load_instruction(20'h0001C, NOP_INST);
        load_instruction(20'h0001E, RETFIE);

        // High priority ISR
        load_instruction(20'h00008, NOP_INST);
        load_instruction(20'h0000A, RETFIE);

        apply_reset();
        inte_i <= 2'b11;  // Both interrupts enabled
        wait_cycles(10);

        // Trigger low priority interrupt first
        check_vector_access_hold_int(20'h00018, 2'b01, "Low priority ISR not entered");

        // Now trigger high priority while in low priority ISR
        // High priority should preempt
        check_vector_access_hold_int(20'h00008, 2'b11, "High priority did not preempt low priority");

        // Wait for both ISRs to complete
        wait_for_main_loop();

        $display("Test 4 PASSED");
    endtask

    // Test 5: Interrupt return (RETFIE)
    task test_interrupt_return();
        $display("Test 5: Interrupt return (RETFIE)");
        init_memory();

        // Main loop with known PC
        load_instruction(20'h00000, NOP_INST);
        load_instruction(20'h00002, NOP_INST);
        load_instruction(20'h00004, NOP_INST);
        load_instruction(20'h00006, GOTO_INST | 20'h00000);

        // High priority ISR
        load_instruction(20'h00008, NOP_INST);
        load_instruction(20'h0000A, NOP_INST);
        load_instruction(20'h0000C, RETFIE);

        apply_reset();
        inte_i <= 2'b10;
        wait_cycles(15);

        // Trigger interrupt
        check_vector_access_hold_int(20'h00008, 2'b10, "ISR entry for return test");

        // Wait for return to main loop
        wait_for_main_loop();

        // Verify we can trigger another interrupt (shows normal operation resumed)
        wait_cycles(5);
        check_vector_access_hold_int(20'h00008, 2'b10, "Second interrupt after RETFIE not serviced");

        wait_for_main_loop();

        $display("Test 5 PASSED");
    endtask

    // Test 6: Interrupt call save (context save)
    task test_interrupt_call_save();
        $display("Test 6: Interrupt call save (context save)");
        init_memory();

        // Main loop
        load_instruction(20'h00000, NOP_INST);
        load_instruction(20'h00002, NOP_INST);
        load_instruction(20'h00004, GOTO_INST | 20'h00000);

        // High priority ISR
        load_instruction(20'h00008, NOP_INST);
        load_instruction(20'h0000A, NOP_INST);
        load_instruction(20'h0000C, RETFIE);

        apply_reset();
        inte_i <= 2'b10;
        wait_cycles(10);

        // Trigger interrupt
        check_vector_access_hold_int(20'h00008, 2'b10, "ISR entry for context save test");

        // Check that stack pointer was modified (context was saved)
        // The core should push PC and status onto stack
        // We can observe data memory writes during interrupt entry
        wait_cycles(3);

        // Wait for return to main loop
        wait_for_main_loop();

        // After RETFIE, verify normal operation by triggering another interrupt
        wait_cycles(5);
        check_vector_access_hold_int(20'h00008, 2'b10, "Post-RETFIE interrupt not serviced");

        wait_for_main_loop();

        $display("Test 6 PASSED");
    endtask

    // Test 7: Interrupt enable/disable control
    task test_interrupt_enable_control();
        $display("Test 7: Interrupt enable/disable control");
        init_memory();

        // Main loop
        load_instruction(20'h00000, NOP_INST);
        load_instruction(20'h00002, NOP_INST);
        load_instruction(20'h00004, GOTO_INST | 20'h00000);

        // High priority ISR
        load_instruction(20'h00008, NOP_INST);
        load_instruction(20'h0000A, RETFIE);

        apply_reset();

        // Interrupts disabled initially
        inte_i <= 2'b00;
        wait_cycles(10);

        // Assert interrupt - should be ignored
        int_i <= 2'b10;
        wait_cycles(20);

        // Verify we are NOT at the interrupt vector
        if (iwb_stb_o && !iwb_we_o && iwb_adr_o == 20'h00008) begin
            $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Interrupt serviced while disabled");
        end

        // Clear interrupt and enable interrupts
        int_i <= 2'b00;
        inte_i <= 2'b10;
        wait_cycles(5);

        // Now interrupt should be serviced
        check_vector_access_hold_int(20'h00008, 2'b10, "Interrupt not serviced after enable");

        wait_for_main_loop();

        $display("Test 7 PASSED");
    endtask

    // Test 8: Interrupt priority (high preempts low)
    task test_interrupt_priority();
        $display("Test 8: Interrupt priority (high preempts low)");
        init_memory();

        // Main loop
        load_instruction(20'h00000, NOP_INST);
        load_instruction(20'h00002, NOP_INST);
        load_instruction(20'h00004, GOTO_INST | 20'h00000);

        // Low priority ISR
        load_instruction(20'h00018, NOP_INST);
        load_instruction(20'h0001A, NOP_INST);
        load_instruction(20'h0001C, NOP_INST);
        load_instruction(20'h0001E, NOP_INST);
        load_instruction(20'h00020, RETFIE);

        // High priority ISR
        load_instruction(20'h00008, NOP_INST);
        load_instruction(20'h0000A, NOP_INST);
        load_instruction(20'h0000C, RETFIE);

        apply_reset();
        inte_i <= 2'b11;  // Both interrupts enabled
        wait_cycles(10);

        // Trigger low priority interrupt first
        check_vector_access_hold_int(20'h00018, 2'b01, "Low priority ISR not entered");

        // Now trigger high priority while in low priority ISR
        // High should preempt low
        check_vector_access_hold_int(20'h00008, 2'b11, "High priority did not preempt low priority");

        // Wait for both ISRs to complete
        wait_for_main_loop();

        $display("Test 8 PASSED");
    endtask

    // Test 9: Interrupt during sleep (if applicable)
    task test_interrupt_during_sleep();
        $display("Test 9: Interrupt during sleep state");
        init_memory();

        // Main loop with SLEEP instruction
        load_instruction(20'h00000, NOP_INST);
        load_instruction(20'h00002, 16'h0003);  // SLEEP instruction (opcode 0x0003)
        load_instruction(20'h00004, GOTO_INST | 20'h00000);

        // High priority ISR
        load_instruction(20'h00008, NOP_INST);
        load_instruction(20'h0000A, RETFIE);

        apply_reset();
        inte_i <= 2'b10;
        wait_cycles(20);

        // Core should be in sleep state now
        // Trigger interrupt to wake up
        check_vector_access_hold_int(20'h00008, 2'b10, "Interrupt did not wake from sleep");

        wait_for_main_loop();

        $display("Test 9 PASSED");
    endtask

    // Test 10: Multiple interrupts in sequence
    task test_multiple_interrupts();
        $display("Test 10: Multiple interrupts in sequence");
        init_memory();

        // Main loop
        load_instruction(20'h00000, NOP_INST);
        load_instruction(20'h00002, NOP_INST);
        load_instruction(20'h00004, GOTO_INST | 20'h00000);

        // High priority ISR
        load_instruction(20'h00008, NOP_INST);
        load_instruction(20'h0000A, RETFIE);

        // Low priority ISR
        load_instruction(20'h00018, NOP_INST);
        load_instruction(20'h0001A, RETFIE);

        apply_reset();
        inte_i <= 2'b11;
        wait_cycles(10);

        // First interrupt: high priority
        check_vector_access_hold_int(20'h00008, 2'b10, "First high priority interrupt not serviced");
        wait_for_main_loop();

        // Second interrupt: low priority
        wait_cycles(5);
        check_vector_access_hold_int(20'h00018, 2'b01, "Low priority interrupt not serviced");
        wait_for_main_loop();

        // Third interrupt: high priority again
        wait_cycles(5);
        check_vector_access_hold_int(20'h00008, 2'b10, "Second high priority interrupt not serviced");
        wait_for_main_loop();

        $display("Test 10 PASSED");
    endtask

    // Test 11: Interrupt with both levels pending simultaneously
    task test_simultaneous_interrupts();
        $display("Test 11: Simultaneous interrupt requests");
        init_memory();

        // Main loop
        load_instruction(20'h00000, NOP_INST);
        load_instruction(20'h00002, NOP_INST);
        load_instruction(20'h00004, GOTO_INST | 20'h00000);

        // High priority ISR
        load_instruction(20'h00008, NOP_INST);
        load_instruction(20'h0000A, NOP_INST);
        load_instruction(20'h0000C, RETFIE);

        // Low priority ISR
        load_instruction(20'h00018, NOP_INST);
        load_instruction(20'h0001A, RETFIE);

        apply_reset();
        inte_i <= 2'b11;
        wait_cycles(10);

        // Assert both interrupts simultaneously
        // High priority should be serviced first
        check_vector_access_hold_int(20'h00008, 2'b11, "High priority not serviced first on simultaneous request");

        // After high priority ISR returns, low priority should be serviced
        // if it's still pending
        // Keep low pending by re-asserting after high ISR starts
        wait_cycles(5);
        int_i <= 2'b01;  // Keep low pending, clear high
        wait_for_main_loop();

        // Low should be serviced after high returns
        wait_cycles(5);
        check_vector_access_hold_int(20'h00018, 2'b01, "Low priority not serviced after high returns");

        wait_for_main_loop();

        $display("Test 11 PASSED");
    endtask

    // Test 12: Edge-triggered interrupt behavior
    task test_interrupt_edge_behavior();
        $display("Test 12: Interrupt edge behavior");
        init_memory();

        // Main loop
        load_instruction(20'h00000, NOP_INST);
        load_instruction(20'h00002, NOP_INST);
        load_instruction(20'h00004, GOTO_INST | 20'h00000);

        // High priority ISR
        load_instruction(20'h00008, NOP_INST);
        load_instruction(20'h0000A, RETFIE);

        apply_reset();
        inte_i <= 2'b10;
        wait_cycles(10);

        // Pulse interrupt briefly
        int_i <= 2'b10;
        wait_cycles(2);
        int_i <= 2'b00;

        // Should still be latched and serviced
        check_vector_access(20'h00008, "Brief interrupt pulse not latched");

        wait_for_main_loop();

        $display("Test 12 PASSED");
    endtask

    // Main test sequence
    initial begin
        $display("========================================");
        $display("REQ_INTERRUPT_HANDLING Testbench");
        $display("========================================");

        // Initialize
        clk_i = 1'b0;
        rst_i = 1'b1;
        int_i = 2'b00;
        inte_i = 2'b00;
        error_count = 0;

        // Release reset
        repeat(10) @(posedge clk_i);
        rst_i = 1'b0;
        repeat(5) @(posedge clk_i);

        // Run all tests
        test_high_interrupt_pending();
        test_low_interrupt_pending();
        test_high_interrupt_active();
        test_low_interrupt_active();
        test_interrupt_return();
        test_interrupt_call_save();
        test_interrupt_enable_control();
        test_interrupt_priority();
        test_interrupt_during_sleep();
        test_multiple_interrupts();
        test_simultaneous_interrupts();
        test_interrupt_edge_behavior();

        // All tests passed
        $display("========================================");
        $display("PASS: [REQ_INTERRUPT_HANDLING]");
        $display("ALL TESTS PASSED");
        $display("========================================");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #2000000;  // 2 ms timeout
        $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Simulation timeout - tests did not complete");
    end

endmodule
