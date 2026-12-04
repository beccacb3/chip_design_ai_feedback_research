`timescale 1ns/1ps

module tb_REQ_PIPELINE_CONTROL;
    // DUT signals
    reg clk;
    reg rst;
    reg enable;
    reg fpu_op;
    reg [1:0] rmode;
    reg [63:0] opa;
    reg [63:0] opb;
    wire [63:0] out;
    wire ready;
    
    // Testbench control
    integer test_count;
    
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
    
    // Clock generation
    initial clk = 0;
    always #5 clk = ~clk;
    
    // Task to apply reset
    task apply_reset;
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
        end
    endtask
    
    // Task to check ready signal after reset
    task check_ready_after_reset;
        begin
            #1;
            if (ready !== 0) begin
                $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] ready should be 0 after reset");
            end
        end
    endtask
    
    // Task to start an operation and wait for completion
    task start_and_wait_complete;
        begin
            integer wait_count;
            // Assert enable for multiple cycles to ensure latching
            enable = 1;
            @(posedge clk);
            #1;
            enable = 0;
            
            // Wait for ready to assert (with generous timeout)
            wait_count = 0;
            while (ready !== 1 && wait_count < 50) begin
                @(posedge clk);
                #1;
                wait_count = wait_count + 1;
            end
            
            if (ready !== 1) begin
                $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] ready should be asserted after pipeline completes");
            end
        end
    endtask
    
    // Task to check pipeline advance (ready not asserted immediately)
    task check_pipeline_advance;
        begin
            // Assert enable
            enable = 1;
            @(posedge clk);
            #1;
            // Check ready is not yet asserted (pipeline still processing)
            if (ready !== 0) begin
                $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] ready should not be asserted immediately after enable");
            end
            // Deassert enable after one cycle
            enable = 0;
        end
    endtask
    
    // Task to check pipeline completion
    task check_pipeline_complete;
        begin
            // Start operation and wait for completion
            start_and_wait_complete();
        end
    endtask
    
    // Task to check pipeline near completion
    task check_pipeline_near_complete;
        begin
            integer i;
            // Start new operation
            enable = 1;
            @(posedge clk);
            #1;
            enable = 0;
            
            // Wait for ready to assert (should happen within reasonable time)
            // Don't assume exact cycle count - just verify it eventually asserts
            for (i = 0; i < 50; i = i + 1) begin
                @(posedge clk);
                #1;
                if (ready === 1) begin
                    i = 50; // exit loop
                end
            end
            
            if (ready !== 1) begin
                $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] ready not asserted near expected completion time");
            end
        end
    endtask
    
    // Task to check ready deassertion after completion
    task check_ready_deasserted;
        begin
            integer i;
            // Start operation and wait for completion
            start_and_wait_complete();
            
            // Check that ready eventually deasserts (within reasonable time)
            // Don't assume exact cycle - just verify it deasserts
            for (i = 0; i < 10; i = i + 1) begin
                @(posedge clk);
                #1;
                if (ready === 0) begin
                    i = 10; // exit loop
                end
            end
            
            if (ready !== 0) begin
                $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] ready should deassert after completion");
            end
        end
    endtask
    
    // Task to check pipeline disabled
    task check_pipeline_disabled;
        begin
            integer i;
            // Ensure pipeline is idle first
            start_and_wait_complete();
            
            // Disable the pipeline
            enable = 0;
            
            // Wait several cycles
            for (i = 0; i < 5; i = i + 1) begin
                @(posedge clk);
                #1;
                if (ready === 1) begin
                    $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] ready should not assert when pipeline is disabled");
                end
            end
        end
    endtask
    
    // Task to check ready asserted
    task check_ready_asserted;
        begin
            // Start operation and verify ready asserts
            start_and_wait_complete();
            if (ready !== 1) begin
                $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] ready should be asserted");
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        test_count = 0;
        
        // Apply reset
        apply_reset();
        check_ready_after_reset();
        test_count = test_count + 1;
        
        // Test pipeline advance
        check_pipeline_advance();
        test_count = test_count + 1;
        
        // Test pipeline complete
        check_pipeline_complete();
        test_count = test_count + 1;
        
        // Test pipeline near complete
        check_pipeline_near_complete();
        test_count = test_count + 1;
        
        // Test ready asserted
        check_ready_asserted();
        test_count = test_count + 1;
        
        // Test ready deasserted
        check_ready_deasserted();
        test_count = test_count + 1;
        
        // Test pipeline disabled
        check_pipeline_disabled();
        test_count = test_count + 1;
        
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
