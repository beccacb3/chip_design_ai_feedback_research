module tb_REQ_INCREMENT;
    // DUT signals
    logic clk;
    logic reset;
    logic en;
    logic [3:0] q;
    
    // Expected value tracking
    logic [3:0] expected_q;
    
    // Clock period
    localparam CLK_PERIOD = 10;
    
    // DUT instantiation
    counter4 dut (
        .clk(clk),
        .reset(reset),
        .en(en),
        .q(q)
    );
    
    // Clock generation
    initial begin
        clk = 0;
        forever #(CLK_PERIOD/2) clk = ~clk;
    end
    
    // Task to apply reset
    task apply_reset();
        reset = 1;
        en = 0;
        @(posedge clk);
        #1;
        reset = 0;
        expected_q = 0;
    endtask
    
    // Task to check current q value
    task check_q(input logic [3:0] expected, input string scenario);
        if (q !== expected) begin
            $fatal(1, "[REQ_INCREMENT] FAIL: %s - q=%0d, expected=%0d", scenario, q, expected);
        end
    endtask
    
    // Task to perform one increment cycle
    task do_increment();
        en = 1;
        @(posedge clk);
        #1;
        expected_q = (expected_q + 1) & 4'hF;
        check_q(expected_q, "increment_active");
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        reset = 0;
        en = 0;
        expected_q = 0;
        
        // Wait for initial stabilization
        #(CLK_PERIOD);
        
        // Test scenario: increment_active
        // Reset the counter first
        apply_reset();
        check_q(0, "after_reset");
        
        // Test increment from 0 to 15 (full wrap)
        for (int i = 0; i < 16; i++) begin
            do_increment();
        end
        
        // Verify wrap from 15 to 0
        check_q(0, "wrap_to_zero");
        
        // Test increment with en=0 (hold)
        en = 0;
        @(posedge clk);
        #1;
        check_q(0, "hold_when_disabled");
        
        // Test increment again
        do_increment();
        check_q(1, "increment_after_hold");
        
        // Test multiple increments
        for (int i = 0; i < 5; i++) begin
            do_increment();
        end
        check_q(6, "multiple_increments");
        
        // Test reset during operation
        apply_reset();
        check_q(0, "reset_during_operation");
        
        // Final increment test
        do_increment();
        check_q(1, "final_increment");
        
        // All tests passed
        $display("PASS: [REQ_INCREMENT]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "[REQ_INCREMENT] FAIL: Testbench timeout");
    end

endmodule
