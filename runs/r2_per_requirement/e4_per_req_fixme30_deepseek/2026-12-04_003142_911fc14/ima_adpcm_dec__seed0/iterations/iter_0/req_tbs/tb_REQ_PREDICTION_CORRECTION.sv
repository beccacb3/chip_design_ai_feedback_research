module tb_REQ_PREDICTION_CORRECTION;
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
    
    // Clock generation
    initial begin
        clock = 0;
        forever #5 clock = ~clock;
    end
    
    // Task to apply reset
    task apply_reset();
        begin
            reset = 1;
            inPCM = 4'b0000;
            inValid = 0;
            inPredictSamp = 16'h0000;
            inStepIndex = 7'h00;
            inStateLoad = 0;
            @(posedge clock);
            #1;
            reset = 0;
        end
    endtask
    
    // Task to load initial state
    task load_state(input [15:0] pred_samp, input [6:0] step_idx);
        begin
            @(posedge clock);
            #1;
            inPredictSamp = pred_samp;
            inStepIndex = step_idx;
            inStateLoad = 1;
            @(posedge clock);
            #1;
            inStateLoad = 0;
        end
    endtask
    
    // Task to send one ADPCM sample and check output
    task send_sample(input [3:0] adpcm_code, input [15:0] expected_out);
        begin
            @(posedge clock);
            #1;
            inPCM = adpcm_code;
            inValid = 1;
            @(posedge clock);
            #1;
            inValid = 0;
            
            // Wait for output valid
            wait(outValid);
            #1;
            
            // Check output
            if (outSamp !== expected_out) begin
                $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] Output mismatch: expected %04h, got %04h", expected_out, outSamp);
            end
        end
    endtask
    
    // Test 1: Subtract difference (sign bit = 1)
    task test_subtract_difference();
        begin
            $display("Testing subtract difference scenario...");
            
            // Reset and load initial state
            apply_reset();
            load_state(16'h1000, 7'h10);
            
            // Send ADPCM code with sign bit set (e.g., 4'b1000)
            // Expected: predictor - dequantized difference
            // For step index 0x10, step size = 128 (from IMA table)
            // dequantSamp = (2*code_low + 1) * stepSize / 8
            // For code 4'b1000: code_low = 0, dequantSamp = 1 * 128 / 8 = 16
            // Expected output = 0x1000 - 16 = 0x0FF0
            send_sample(4'b1000, 16'h0FF0);
            
            // Test another value with sign bit set
            // For code 4'b1111: code_low = 7, dequantSamp = 15 * 128 / 8 = 240
            // Expected output = 0x0FF0 - 240 = 0x0F00
            send_sample(4'b1111, 16'h0F00);
        end
    endtask
    
    // Test 2: Add difference (sign bit = 0)
    task test_add_difference();
        begin
            $display("Testing add difference scenario...");
            
            // Reset and load initial state
            apply_reset();
            load_state(16'h0800, 7'h20);
            
            // Send ADPCM code with sign bit clear (e.g., 4'b0000)
            // For step index 0x20, step size = 256 (from IMA table)
            // For code 4'b0000: code_low = 0, dequantSamp = 1 * 256 / 8 = 32
            // Expected output = 0x0800 + 32 = 0x0820
            send_sample(4'b0000, 16'h0820);
            
            // Test another value with sign bit clear
            // For code 4'b0111: code_low = 7, dequantSamp = 15 * 256 / 8 = 480
            // Expected output = 0x0820 + 480 = 0x0A00
            send_sample(4'b0111, 16'h0A00);
        end
    endtask
    
    // Main test sequence
    initial begin
        test_count = 0;
        
        // Run tests
        test_subtract_difference();
        test_add_difference();
        
        // All tests passed
        $display("PASS: [REQ_PREDICTION_CORRECTION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] Test timeout");
    end

endmodule
