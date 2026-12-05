`timescale 1ns/1ps

module tb_REQ_PIPELINE_CONTROL;
    // DUT signals
    reg clk;
    reg rst;
    reg enable;
    reg fpu_op;
    reg [1:0] rmode;
    reg [63:0] opa, opb;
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
            @(posedge clk);
            #1;
        end
    endtask
    
    // Task to check ready deasserted after reset
    task check_ready_deasserted;
        begin
            if (ready !== 0) begin
                $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] ready should be deasserted after reset");
            end
        end
    endtask
    
    // Task to check pipeline advance with enable held high
    task check_pipeline_advance;
        begin
            integer cycle_count;
            // Assert enable and keep it high
            enable = 1;
            cycle_count = 0;
            // Check ready is not asserted immediately (pipeline still processing)
            @(posedge clk);
            #1;
            if (ready !== 0) begin
                $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] ready asserted too early after enable");
            end
            // Wait a few cycles to verify pipeline advances
            while (ready !== 1 && cycle_count < 20) begin
                @(posedge clk);
                #1;
                cycle_count = cycle_count + 1;
            end
            if (ready !== 1) begin
                $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] pipeline did not advance to completion");
            end
            // Deassert enable after completion
            enable = 0;
        end
    endtask
    
    // Task to check pipeline completion with enable held high
    task check_pipeline_complete;
        begin
            integer wait_cycles;
            // Start operation with enable held high
            enable = 1;
            wait_cycles = 0;
            while (ready !== 1 && wait_cycles < 100) begin
                @(posedge clk);
                #1;
                wait_cycles = wait_cycles + 1;
            end
            if (ready !== 1) begin
                $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] ready not asserted within expected pipeline latency");
            end
            enable = 0;
        end
    endtask
    
    // Task to check pipeline near complete (ready asserted at expected time)
    task check_pipeline_near_complete;
        begin
            integer cycle_count;
            // Count cycles from enable assertion to ready assertion
            cycle_count = 0;
            enable = 1;
            @(posedge clk);
            #1;
            while (ready !== 1 && cycle_count < 100) begin
                @(posedge clk);
                #1;
                cycle_count = cycle_count + 1;
            end
            if (ready !== 1) begin
                $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] pipeline did not complete");
            end
            // Check ready remains asserted for at least one cycle
            @(posedge clk);
            #1;
            if (ready !== 1) begin
                $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] ready deasserted too early");
            end
            enable = 0;
        end
    endtask
    
    // Task to check ready asserted
    task check_ready_asserted;
        begin
            if (ready !== 1) begin
                $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] ready should be asserted");
            end
        end
    endtask
    
    // Task to check ready deasserted when idle
    task check_ready_deasserted_after_complete;
        begin
            // After pipeline completes and enable is deasserted, ready should deassert
            enable = 0;
            @(posedge clk);
            #1;
            if (ready !== 0) begin
                $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] ready should be deasserted when idle");
            end
        end
    endtask
    
    // Task to check pipeline disabled (enable low, no operation)
    task check_pipeline_disabled;
        begin
            // When enable is deasserted, pipeline should not advance
            enable = 0;
            @(posedge clk);
            #1;
            // Check ready is not asserted (pipeline not processing)
            if (ready !== 0) begin
                $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] ready asserted when pipeline disabled");
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        test_count = 0;
        
        // Apply reset
        apply_reset();
        check_ready_deasserted();
        test_count = test_count + 1;
        
        // Test pipeline advance (enable held high)
        check_pipeline_advance();
        test_count = test_count + 1;
        
        // Test pipeline complete (enable held high)
        check_pipeline_complete();
        test_count = test_count + 1;
        
        // Test pipeline near complete
        check_pipeline_near_complete();
        test_count = test_count + 1;
        
        // Test ready asserted
        check_ready_asserted();
        test_count = test_count + 1;
        
        // Test ready deasserted when idle
        check_ready_deasserted_after_complete();
        test_count = test_count + 1;
        
        // Test pipeline disabled
        check_pipeline_disabled();
        test_count = test_count + 1;
        
        // Additional test: pipeline advance with multiple enables held high
        begin
            integer i;
            // Reset again
            apply_reset();
            // Enable for multiple cycles (held high)
            enable = 1;
            for (i = 0; i < 3; i = i + 1) begin
                @(posedge clk);
                #1;
                if (ready !== 0) begin
                    $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] ready asserted prematurely during multi-cycle enable");
                end
            end
            // Wait for completion with enable still high
            while (ready !== 1) begin
                @(posedge clk);
                #1;
            end
            enable = 0;
            test_count = test_count + 1;
        end
        
        // Test ready deasserted after new operation starts
        begin
            // Reset again
            apply_reset();
            // Complete first operation with enable held high
            enable = 1;
            while (ready !== 1) begin
                @(posedge clk);
                #1;
            end
            enable = 0;
            // Wait for ready to deassert
            @(posedge clk);
            #1;
            if (ready !== 0) begin
                $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] ready not deasserted after enable deasserted");
            end
            // Start new operation
            enable = 1;
            @(posedge clk);
            #1;
            // Ready should be deasserted for new operation
            if (ready !== 0) begin
                $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] ready not deasserted for new operation");
            end
            // Complete the operation
            while (ready !== 1) begin
                @(posedge clk);
                #1;
            end
            enable = 0;
            test_count = test_count + 1;
        end
        
        // All tests passed
        $display("PASS: [REQ_PIPELINE_CONTROL]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] Testbench timeout");
    end

endmodule
