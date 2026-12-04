`timescale 1ns/1ps

module tb_REQ_OUTPUT_GENERATION;
    // DUT interface signals
    logic clock;
    logic reset;
    logic [3:0] inPCM;
    logic inValid;
    logic inReady;
    logic [15:0] inPredictSamp;
    logic [6:0] inStepIndex;
    logic inStateLoad;
    logic [15:0] outSamp;
    logic outValid;
    
    // Testbench control
    integer test_count;
    
    // Clock generation
    initial begin
        clock = 0;
        forever #5 clock = ~clock;
    end
    
    // DUT instantiation
    ima_adpcm_dec dut (
        .clock(clock),
        .reset(reset),
        .inPCM(inPCM),
        .inValid(inValid),
        .inReady(inReady),
        .inPredictSamp(inPredictSamp),
        .inStepIndex(inStepIndex),
        .inStateLoad(inStateLoad),
        .outSamp(outSamp),
        .outValid(outValid)
    );
    
    // Task to initialize/reset DUT
    task reset_dut();
        begin
            reset = 1;
            inPCM = 4'd0;
            inValid = 0;
            inPredictSamp = 16'd0;
            inStepIndex = 7'd0;
            inStateLoad = 0;
            @(posedge clock);
            #1;
            reset = 0;
            @(posedge clock);
            #1;
        end
    endtask
    
    // Task to load initial state
    task load_state(input [15:0] pred, input [6:0] step_idx);
        begin
            @(posedge clock);
            #1;
            inPredictSamp = pred;
            inStepIndex = step_idx;
            inStateLoad = 1;
            @(posedge clock);
            #1;
            inStateLoad = 0;
            @(posedge clock);
            #1;
        end
    endtask
    
    // Task to send one ADPCM sample
    task send_sample(input [3:0] pcm_data);
        begin
            @(posedge clock);
            #1;
            inPCM = pcm_data;
            inValid = 1;
            @(posedge clock);
            #1;
            inValid = 0;
            @(posedge clock);
            #1;
        end
    endtask
    
    // Task to check output
    task check_output(input [15:0] expected_samp, input string test_name);
        begin
            // Wait for output valid
            wait(outValid == 1);
            #1;
            if (outSamp !== expected_samp) begin
                $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] %s: Expected outSamp=%0d, got %0d", 
                       test_name, expected_samp, outSamp);
            end
            // Wait for output valid to deassert
            @(posedge clock);
            #1;
        end
    endtask
    
    // Test 1: output_positive_overflow
    // Set predictor to near max positive, then use ADPCM code that causes overflow
    task test_positive_overflow();
        begin
            $display("Running test: output_positive_overflow");
            
            // Reset DUT
            reset_dut();
            
            // Load state with predictor near max positive (0x7FFF)
            // Use step index 0 for small step size
            load_state(16'h7FFF, 7'd0);
            
            // Send ADPCM code 0x7 (1111) which should cause positive overflow
            // This code has sign bit 1 and magnitude 7, causing maximum positive delta
            send_sample(4'h7);
            
            // Expected output: saturated to max positive 16-bit value (0x7FFF)
            check_output(16'h7FFF, "output_positive_overflow");
            
            $display("PASS: output_positive_overflow test completed");
        end
    endtask
    
    // Test 2: output_normal
    // Set predictor to a normal value and verify normal output
    task test_normal_output();
        begin
            $display("Running test: output_normal");
            
            // Reset DUT
            reset_dut();
            
            // Load state with predictor at 0x1000 and step index 0
            load_state(16'h1000, 7'd0);
            
            // Send ADPCM code 0x0 (0000) - no change, should output predictor value
            send_sample(4'h0);
            
            // Expected output: predictor value (0x1000)
            check_output(16'h1000, "output_normal");
            
            $display("PASS: output_normal test completed");
        end
    endtask
    
    // Test 3: output_negative_overflow (additional corner case)
    task test_negative_overflow();
        begin
            $display("Running test: output_negative_overflow");
            
            // Reset DUT
            reset_dut();
            
            // Load state with predictor near max negative (0x8000)
            load_state(16'h8000, 7'd0);
            
            // Send ADPCM code 0x8 (1000) - sign bit 1, magnitude 0
            // This should cause negative overflow
            send_sample(4'h8);
            
            // Expected output: saturated to max negative 16-bit value (0x8000)
            check_output(16'h8000, "output_negative_overflow");
            
            $display("PASS: output_negative_overflow test completed");
        end
    endtask
    
    // Main test sequence
    initial begin
        test_count = 0;
        
        // Run all tests
        test_positive_overflow();
        test_count++;
        
        test_normal_output();
        test_count++;
        
        test_negative_overflow();
        test_count++;
        
        // All tests passed
        $display("PASS: [REQ_OUTPUT_GENERATION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Testbench timeout");
    end

endmodule
