`timescale 1ns/1ps

module tb_REQ_RESET;
    // DUT signals
    reg clk;
    reg rst;
    reg enable;
    reg fpu_op;
    reg [1:0] rmode;
    reg [63:0] opa, opb;
    wire [63:0] out;
    wire ready;
    
    // Clock generation
    initial clk = 0;
    always #5 clk = ~clk;
    
    // DUT instantiation
    fpu_addsub dut (
        .clk(clk),
        .rst(rst),
        .enable(enable),
        .fpu_op(fpu_op),
        .rmode(rmode),
        .opa(opa),
        .opb(opb),
        .out(out),
        .ready(ready)
    );
    
    // Test control
    integer errors;
    
    // Task to check reset state
    task check_reset_state;
        input [63:0] expected_out;
        input expected_ready;
        input string scenario;
        begin
            #1; // Small delay to settle
            if (out !== expected_out) begin
                $fatal(1, "FAIL: [REQ_RESET] %s - out mismatch: expected %h, got %h", scenario, expected_out, out);
            end
            if (ready !== expected_ready) begin
                $fatal(1, "FAIL: [REQ_RESET] %s - ready mismatch: expected %b, got %b", scenario, expected_ready, ready);
            end
        end
    endtask
    
    // Task to apply reset
    task apply_reset;
        begin
            rst = 1;
            enable = 0;
            fpu_op = 0;
            rmode = 2'b00;
            opa = 64'h3FF0000000000000; // 1.0
            opb = 64'h4000000000000000; // 2.0
            @(posedge clk);
            #1;
            rst = 0;
        end
    endtask
    
    // Test scenarios
    initial begin
        // Initialize signals
        rst = 0;
        enable = 0;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h0000000000000000;
        opb = 64'h0000000000000000;
        
        // Wait for initial reset
        #10;
        
        // Scenario 1: reset_asserted
        $display("Testing reset_asserted scenario...");
        rst = 1;
        enable = 0;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h4000000000000000; // 2.0
        
        // Check reset state after clock edge
        @(posedge clk);
        #1;
        check_reset_state(64'h0000000000000000, 1'b0, "reset_asserted");
        
        // Hold reset for multiple cycles
        repeat (3) @(posedge clk);
        #1;
        check_reset_state(64'h0000000000000000, 1'b0, "reset_asserted_multiple_cycles");
        
        // Scenario 2: reset_with_enable
        $display("Testing reset_with_enable scenario...");
        rst = 1;
        enable = 1;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h4000000000000000; // 2.0
        
        @(posedge clk);
        #1;
        check_reset_state(64'h0000000000000000, 1'b0, "reset_with_enable");
        
        // Hold reset with enable for multiple cycles
        repeat (3) @(posedge clk);
        #1;
        check_reset_state(64'h0000000000000000, 1'b0, "reset_with_enable_multiple_cycles");
        
        // Scenario 3: reset_without_enable
        $display("Testing reset_without_enable scenario...");
        rst = 1;
        enable = 0;
        fpu_op = 1;
        rmode = 2'b11;
        opa = 64'h7FF0000000000000; // Infinity
        opb = 64'hFFF0000000000000; // -Infinity
        
        @(posedge clk);
        #1;
        check_reset_state(64'h0000000000000000, 1'b0, "reset_without_enable");
        
        // Hold reset without enable for multiple cycles
        repeat (3) @(posedge clk);
        #1;
        check_reset_state(64'h0000000000000000, 1'b0, "reset_without_enable_multiple_cycles");
        
        // Test reset deassertion and normal operation
        $display("Testing reset deassertion...");
        rst = 0;
        enable = 1;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h4000000000000000; // 2.0
        
        // Wait for operation to complete
        wait (ready === 1'b1);
        #1;
        
        // Check that operation completed correctly (1.0 + 2.0 = 3.0)
        if (out !== 64'h4008000000000000) begin
            $fatal(1, "FAIL: [REQ_RESET] post_reset_operation - expected 3.0, got %h", out);
        end
        
        // Test reset during operation
        $display("Testing reset during operation...");
        rst = 0;
        enable = 1;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h4000000000000000; // 2.0
        
        // Wait a few cycles then assert reset
        repeat (2) @(posedge clk);
        rst = 1;
        @(posedge clk);
        #1;
        check_reset_state(64'h0000000000000000, 1'b0, "reset_during_operation");
        
        // Deassert reset and verify clean state
        rst = 0;
        @(posedge clk);
        #1;
        check_reset_state(64'h0000000000000000, 1'b0, "post_reset_clean_state");
        
        // Test reset with different input values
        $display("Testing reset with various inputs...");
        rst = 1;
        enable = 1;
        fpu_op = 1;
        rmode = 2'b10;
        opa = 64'h8000000000000000; // -0.0
        opb = 64'h7FF0000000000000; // +Infinity
        
        @(posedge clk);
        #1;
        check_reset_state(64'h0000000000000000, 1'b0, "reset_various_inputs");
        
        // Final reset check
        rst = 1;
        enable = 0;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h0000000000000000;
        opb = 64'h0000000000000000;
        
        @(posedge clk);
        #1;
        check_reset_state(64'h0000000000000000, 1'b0, "final_reset_check");
        
        // All tests passed
        $display("PASS: [REQ_RESET]");
        $finish;
    end
    
    // Monitor for unexpected behavior
    always @(posedge clk) begin
        if (rst === 1'b1) begin
            // During reset, output should be zero
            if (out !== 64'h0000000000000000) begin
                $fatal(1, "FAIL: [REQ_RESET] output not zero during reset");
            end
            if (ready !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] ready not zero during reset");
            end
        end
    end
    
endmodule
