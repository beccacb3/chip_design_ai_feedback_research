module tb_REQ_PIPELINE_CONTROL;
    // DUT signals
    logic clk;
    logic rst;
    logic enable;
    logic fpu_op;
    logic [1:0] rmode;
    logic [63:0] opa, opb;
    logic [63:0] out;
    logic ready;
    
    // Testbench control
    integer test_count;
    integer errors;
    
    // Clock generation
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end
    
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
    
    // Task to apply reset
    task apply_reset();
        begin
            rst = 1;
            enable = 0;
            fpu_op = 0;
            rmode = 2'b00;
            opa = 64'h3FF0000000000000; // 1.0
            opb = 64'h3FF0000000000000; // 1.0
            @(posedge clk);
            #1;
            rst = 0;
            @(posedge clk);
            #1;
        end
    endtask
    
    // Task to check ready signal
    task check_ready(input logic expected, input string scenario);
        begin
            if (ready !== expected) begin
                $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] %s: ready = %b, expected %b", scenario, ready, expected);
            end
        end
    endtask
    
    // Task to check pipeline advance (count register behavior)
    task check_pipeline_advance();
        begin
            // After reset, ready should be low
            check_ready(0, "pipeline_disabled");
            
            // Assert enable
            enable = 1;
            @(posedge clk);
            #1;
            
            // Ready should still be low (pipeline processing)
            check_ready(0, "pipeline_advance");
            
            // Wait for pipeline to complete (should take multiple cycles)
            // The pipeline has 16 stages based on rm_1 to rm_16 registers
            repeat(20) begin
                @(posedge clk);
                #1;
                if (ready) begin
                    // Pipeline completed
                    check_ready(1, "pipeline_complete");
                    break;
                end
            end
            
            // Check ready is asserted after pipeline completion
            check_ready(1, "ready_asserted");
            
            // Deassert enable
            enable = 0;
            @(posedge clk);
            #1;
            
            // Ready should remain high until next operation
            check_ready(1, "ready_asserted");
        end
    endtask
    
    // Task to test pipeline near completion
    task check_pipeline_near_complete();
        begin
            // Start a new operation
            enable = 1;
            @(posedge clk);
            #1;
            
            // Check ready is deasserted during processing
            check_ready(0, "ready_deasserted");
            
            // Wait for pipeline to complete
            repeat(20) begin
                @(posedge clk);
                #1;
                if (ready) begin
                    check_ready(1, "pipeline_near_complete");
                    break;
                end
            end
            
            // Verify ready stays high
            check_ready(1, "ready_asserted");
            
            // Deassert enable
            enable = 0;
        end
    endtask
    
    // Task to test pipeline disabled
    task check_pipeline_disabled();
        begin
            // Reset the module
            apply_reset();
            
            // Keep enable low
            enable = 0;
            @(posedge clk);
            #1;
            
            // Ready should be low
            check_ready(0, "pipeline_disabled");
            
            // Assert enable for one cycle then deassert
            enable = 1;
            @(posedge clk);
            #1;
            enable = 0;
            
            // Pipeline should still process
            repeat(20) begin
                @(posedge clk);
                #1;
                if (ready) begin
                    check_ready(1, "pipeline_complete");
                    break;
                end
            end
            
            // Verify ready is asserted
            check_ready(1, "ready_asserted");
        end
    endtask
    
    // Main test sequence
    initial begin
        test_count = 0;
        errors = 0;
        
        // Initialize signals
        rst = 0;
        enable = 0;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h3FF0000000000000; // 1.0
        
        // Apply reset
        apply_reset();
        
        // Test 1: Pipeline advance and complete
        $display("Testing pipeline advance and complete...");
        check_pipeline_advance();
        test_count++;
        
        // Test 2: Pipeline near complete
        $display("Testing pipeline near complete...");
        check_pipeline_near_complete();
        test_count++;
        
        // Test 3: Pipeline disabled
        $display("Testing pipeline disabled...");
        check_pipeline_disabled();
        test_count++;
        
        // Test 4: Ready deasserted during processing
        $display("Testing ready deasserted...");
        apply_reset();
        enable = 1;
        @(posedge clk);
        #1;
        check_ready(0, "ready_deasserted");
        enable = 0;
        test_count++;
        
        // Test 5: Multiple operations
        $display("Testing multiple operations...");
        apply_reset();
        enable = 1;
        @(posedge clk);
        #1;
        // Wait for first operation to complete
        repeat(20) begin
            @(posedge clk);
            #1;
            if (ready) break;
        end
        check_ready(1, "ready_asserted");
        
        // Start second operation
        enable = 1;
        @(posedge clk);
        #1;
        check_ready(0, "ready_deasserted");
        // Wait for second operation
        repeat(20) begin
            @(posedge clk);
            #1;
            if (ready) break;
        end
        check_ready(1, "ready_asserted");
        enable = 0;
        test_count++;
        
        // Test 6: Pipeline advance with different operands
        $display("Testing pipeline advance with different operands...");
        apply_reset();
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h3FF0000000000000; // 1.0
        enable = 1;
        @(posedge clk);
        #1;
        check_ready(0, "pipeline_advance");
        repeat(20) begin
            @(posedge clk);
            #1;
            if (ready) break;
        end
        check_ready(1, "pipeline_complete");
        enable = 0;
        test_count++;
        
        // Test 7: Pipeline advance with subtraction
        $display("Testing pipeline advance with subtraction...");
        apply_reset();
        fpu_op = 1; // subtraction
        enable = 1;
        @(posedge clk);
        #1;
        check_ready(0, "pipeline_advance");
        repeat(20) begin
            @(posedge clk);
            #1;
            if (ready) break;
        end
        check_ready(1, "pipeline_complete");
        enable = 0;
        fpu_op = 0;
        test_count++;
        
        // Test 8: Pipeline advance with different rounding modes
        $display("Testing pipeline advance with different rounding modes...");
        apply_reset();
        rmode = 2'b01; // round towards zero
        enable = 1;
        @(posedge clk);
        #1;
        check_ready(0, "pipeline_advance");
        repeat(20) begin
            @(posedge clk);
            #1;
            if (ready) break;
        end
        check_ready(1, "pipeline_complete");
        enable = 0;
        test_count++;
        
        // Test 9: Pipeline advance with special values
        $display("Testing pipeline advance with special values...");
        apply_reset();
        opa = 64'h7FF0000000000000; // infinity
        opb = 64'h3FF0000000000000; // 1.0
        enable = 1;
        @(posedge clk);
        #1;
        check_ready(0, "pipeline_advance");
        repeat(20) begin
            @(posedge clk);
            #1;
            if (ready) break;
        end
        check_ready(1, "pipeline_complete");
        enable = 0;
        test_count++;
        
        // Test 10: Pipeline advance with NaN
        $display("Testing pipeline advance with NaN...");
        apply_reset();
        opa = 64'h7FF8000000000000; // NaN
        opb = 64'h3FF0000000000000; // 1.0
        enable = 1;
        @(posedge clk);
        #1;
        check_ready(0, "pipeline_advance");
        repeat(20) begin
            @(posedge clk);
            #1;
            if (ready) break;
        end
        check_ready(1, "pipeline_complete");
        enable = 0;
        test_count++;
        
        // All tests passed
        $display("PASS: [REQ_PIPELINE_CONTROL]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] Testbench timeout");
    end
    
endmodule
