// Testbench for REQ_ASYNC_RESET requirement
// Verifies that active-low reset (rst) clears the FIFO to its default state
// including wp=0, rp=0, gb=0, making the FIFO empty and ready for new operations

`timescale 1ns / 1ps

module tb_REQ_ASYNC_RESET;

    // DUT parameters
    parameter dw = 8;
    
    // Testbench signals
    reg clk;
    reg rst;
    reg clr;
    reg [dw:1] din;
    reg we;
    reg re;
    wire [dw:1] dout;
    wire full;
    wire empty;
    
    // Clock generation
    always #5 clk = ~clk;
    
    // DUT instantiation
    fifo4 #(.dw(dw)) dut (
        .clk(clk),
        .rst(rst),
        .clr(clr),
        .din(din),
        .we(we),
        .dout(dout),
        .re(re),
        .full(full),
        .empty(empty)
    );
    
    // Task to wait one full clock cycle (stimulus applied on negedge, sampled on posedge)
    task wait_cycle();
        @(negedge clk);
        @(posedge clk);
        #1; // Small delay to allow outputs to settle
    endtask
    
    // Task to apply stimulus on negedge and wait for posedge sampling
    task apply_and_sample();
        @(negedge clk);
        @(posedge clk);
        #1;
    endtask
    
    // Task to check reset state (empty=1, full=0)
    task check_reset_state(string scenario);
        // Check empty flag is asserted
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s: empty flag should be 1 after reset, got %b", scenario, empty);
        end
        
        // Check full flag is deasserted
        if (full !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s: full flag should be 0 after reset, got %b", scenario, full);
        end
    endtask
    
    // Task to verify FIFO can accept writes and reads after reset
    task verify_fifo_operational_after_reset(string scenario);
        reg [dw:1] test_data;
        integer i;
        
        // Write 4 values to fill FIFO
        for (i = 0; i < 4; i = i + 1) begin
            test_data = i + 8'hA0;
            @(negedge clk);
            din = test_data;
            we = 1'b1;
            re = 1'b0;
            clr = 1'b0;
            rst = 1'b1;
            
            @(posedge clk);
            #1;
            
            // Wait one full cycle for flags to update
            @(negedge clk);
            @(posedge clk);
            #1;
            
            // After first write, empty should deassert
            if (i == 0) begin
                if (empty !== 1'b0) begin
                    $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s: empty should deassert after first write post-reset", scenario);
                end
            end
            
            // After last write, full should assert
            if (i == 3) begin
                if (full !== 1'b1) begin
                    $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s: full should assert after filling FIFO post-reset", scenario);
                end
            end
        end
        
        // Read back all 4 values
        for (i = 0; i < 4; i = i + 1) begin
            test_data = i + 8'hA0;
            @(negedge clk);
            din = {dw{1'b0}};
            we = 1'b0;
            re = 1'b1;
            clr = 1'b0;
            rst = 1'b1;
            
            @(posedge clk);
            #1;
            
            // Wait one full cycle for data and flags to update
            @(negedge clk);
            @(posedge clk);
            #1;
            
            if (dout !== test_data) begin
                $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s: read data mismatch. Expected %h, got %h at index %0d",
                       scenario, test_data, dout, i);
            end
            
            // After last read, empty should assert
            if (i == 3) begin
                if (empty !== 1'b1) begin
                    $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s: empty should assert after reading all data post-reset", scenario);
                end
            end
        end
    endtask
    
    // Task to apply reset while operations are active
    task apply_reset_during_operation(reg we_active, reg re_active, string scenario);
        reg [dw:1] test_data;
        
        // First, put FIFO in a non-empty state by writing one value
        @(negedge clk);
        din = 8'h55;
        we = 1'b1;
        re = 1'b0;
        clr = 1'b0;
        rst = 1'b1;
        
        @(posedge clk);
        #1;
        
        // Wait one full cycle for flags to update after write
        @(negedge clk);
        @(posedge clk);
        #1;
        
        // Verify FIFO is not empty after write
        if (empty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s: FIFO should not be empty before reset", scenario);
        end
        
        // Now apply reset with specified control signals
        @(negedge clk);
        din = 8'hAA;
        we = we_active;
        re = re_active;
        clr = 1'b0;
        rst = 1'b0; // Assert reset (active low)
        
        @(posedge clk);
        #1;
        
        // Check reset state
        check_reset_state(scenario);
        
        // Deassert reset
        @(negedge clk);
        rst = 1'b1;
        we = 1'b0;
        re = 1'b0;
        
        @(posedge clk);
        #1;
        
        // Verify FIFO is operational
        verify_fifo_operational_after_reset(scenario);
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        clk = 1'b0;
        rst = 1'b1; // Start with reset deasserted
        clr = 1'b0;
        din = {dw{1'b0}};
        we = 1'b0;
        re = 1'b0;
        
        // Wait a few clock cycles for initialization
        repeat(3) @(posedge clk);
        
        // ============================================
        // Scenario 1: reset_asserted
        // Basic reset assertion when FIFO is idle
        // ============================================
        $display("Running scenario: reset_asserted");
        
        // Put FIFO in a known non-empty state first
        @(negedge clk);
        din = 8'h42;
        we = 1'b1;
        re = 1'b0;
        clr = 1'b0;
        rst = 1'b1;
        
        @(posedge clk);
        #1;
        
        // Wait one full cycle for flags to update after write
        @(negedge clk);
        @(posedge clk);
        #1;
        
        // Verify FIFO is not empty after write
        if (empty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_asserted: FIFO should not be empty before reset");
        end
        
        // Assert reset
        @(negedge clk);
        rst = 1'b0;
        we = 1'b0;
        re = 1'b0;
        
        @(posedge clk);
        #1;
        
        // Check reset state
        check_reset_state("reset_asserted");
        
        // Deassert reset
        @(negedge clk);
        rst = 1'b1;
        
        @(posedge clk);
        #1;
        
        // Verify FIFO is operational after reset
        verify_fifo_operational_after_reset("reset_asserted");
        
        $display("PASS: reset_asserted scenario completed");
        
        // =============================================
        // Scenario 2: reset_asserted_with_we
        // Reset asserted while write enable is active
        // ============================================
        $display("Running scenario: reset_asserted_with_we");
        
        apply_reset_during_operation(1'b1, 1'b0, "reset_asserted_with_we");
        
        $display("PASS: reset_asserted_with_we scenario completed");
        
        // ============================================
        // Scenario 3: reset_asserted_with_re
        // Reset asserted while read enable is active
        // ============================================
        $display("Running scenario: reset_asserted_with_re");
        
        apply_reset_during_operation(1'b0, 1'b1, "reset_asserted_with_re");
        
        $display("PASS: reset_asserted_with_re scenario completed");
        
        // ============================================
        // Additional corner case: Reset during simultaneous read and write
        // ============================================
        $display("Running scenario: reset_asserted_with_we_and_re");
        
        apply_reset_during_operation(1'b1, 1'b1, "reset_asserted_with_we_and_re");
        
        $display("PASS: reset_asserted_with_we_and_re scenario completed");
        
        // ============================================
        // Additional corner case: Multiple resets in sequence
        // ============================================
        $display("Running scenario: multiple_resets");
        
        // Fill FIFO partially with two writes
        @(negedge clk);
        din = 8'h11;
        we = 1'b1;
        re = 1'b0;
        clr = 1'b0;
        rst = 1'b1;
        
        @(posedge clk);
        #1;
        
        @(negedge clk);
        din = 8'h22;
        we = 1'b1;
        re = 1'b0;
        
        @(posedge clk);
        #1;
        
        // Wait one full cycle for flags to update after writes
        @(negedge clk);
        @(posedge clk);
        #1;
        
        // Verify FIFO is not empty
        if (empty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] multiple_resets: FIFO should not be empty before first reset");
        end
        
        // First reset
        @(negedge clk);
        rst = 1'b0;
        we = 1'b0;
        re = 1'b0;
        
        @(posedge clk);
        #1;
        
        check_reset_state("multiple_resets_1");
        
        // Deassert reset
        @(negedge clk);
        rst = 1'b1;
        
        @(posedge clk);
        #1;
        
        // Write one value
        @(negedge clk);
        din = 8'h33;
        we = 1'b1;
        re = 1'b0;
        
        @(posedge clk);
        #1;
        
        // Wait one full cycle for flags to update after write
        @(negedge clk);
        @(posedge clk);
        #1;
        
        // Verify not empty after write
        if (empty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] multiple_resets: FIFO should not be empty before second reset");
        end
        
        // Second reset
        @(negedge clk);
        rst = 1'b0;
        we = 1'b0;
        re = 1'b0;
        
        @(posedge clk);
        #1;
        
        check_reset_state("multiple_resets_2");
        
        // Deassert reset
        @(negedge clk);
        rst = 1'b1;
        
        @(posedge clk);
        #1;
        
        // Verify FIFO is operational after multiple resets
        verify_fifo_operational_after_reset("multiple_resets");
        
        $display("PASS: multiple_resets scenario completed");
        
        // ============================================
        // Additional corner case: Reset held for multiple cycles
        // ============================================
        $display("Running scenario: reset_held_multiple_cycles");
        
        // Put FIFO in non-empty state
        @(negedge clk);
        din = 8'h77;
        we = 1'b1;
        re = 1'b0;
        clr = 1'b0;
        rst = 1'b1;
        
        @(posedge clk);
        #1;
        
        // Wait one full cycle for flags to update after write
        @(negedge clk);
        @(posedge clk);
        #1;
        
        // Verify not empty
        if (empty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_held_multiple_cycles: FIFO should not be empty before reset");
        end
        
        // Assert reset and hold for 3 cycles
        @(negedge clk);
        rst = 1'b0;
        we = 1'b0;
        re = 1'b0;
        
        repeat(3) @(posedge clk);
        #1;
        
        // Check reset state is maintained
        check_reset_state("reset_held_multiple_cycles");
        
        // Deassert reset
        @(negedge clk);
        rst = 1'b1;
        
        @(posedge clk);
        #1;
        
        // Verify FIFO is operational
        verify_fifo_operational_after_reset("reset_held_multiple_cycles");
        
        $display("PASS: reset_held_multiple_cycles scenario completed");
        
        // ============================================
        // All tests passed
        // ============================================
        $display("PASS: [REQ_ASYNC_RESET]");
        $display("ALL TESTS PASSED");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_ASYNC_RESET] Simulation timeout - tests did not complete");
    end

endmodule
