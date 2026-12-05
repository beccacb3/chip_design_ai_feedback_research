`timescale 1ns/1ps

module tb_REQ_PREDICTION_CORRECTION;
    // DUT signals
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
    integer errors = 0;
    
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
        reset = 1;
        inValid = 0;
        inStateLoad = 0;
        inPCM = 4'b0;
        inPredictSamp = 16'b0;
        inStepIndex = 7'b0;
        @(posedge clock);
        #1;
        reset = 0;
        @(posedge clock);
        #1;
    endtask
    
    // Task to load initial state
    task load_state(input [15:0] pred, input [6:0] step_idx);
        inStateLoad = 1;
        inPredictSamp = pred;
        inStepIndex = step_idx;
        inValid = 0;
        @(posedge clock);
        #1;
        inStateLoad = 0;
        @(posedge clock);
        #1;
    endtask
    
    // Task to send one ADPCM sample and check output
    task send_sample(input [3:0] code, input [15:0] expected_out);
        inValid = 1;
        inPCM = code;
        @(posedge clock);
        #1;
        inValid = 0;
        // Wait for output valid
        wait(outValid == 1);
        #1;
        if (outSamp !== expected_out) begin
            $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] Output mismatch: expected %0d, got %0d", expected_out, outSamp);
        end
        @(posedge clock);
        #1;
    endtask
    
    // Test 1: Subtract difference (sign bit = 1)
    initial begin
        // Initialize
        apply_reset();
        
        // Load initial state with known values
        // predictorSamp = 1000, stepIndex = 0 (stepSize = 7)
        load_state(16'd1000, 7'd0);
        
        // Send code with sign bit 1 (e.g., 4'b1000 = -0)
        // For stepIndex=0, stepSize=7
        // dequantSamp = (2*0+1)*7/2 = 3 (for code 1000)
        // prePredSamp = 1000 - 3 = 997
        // Expected output = 997
        send_sample(4'b1000, 16'd997);
        
        // Test with larger negative code
        // Load new state
        load_state(16'd500, 7'd1); // stepIndex=1, stepSize=8
        // Code 1111 = -7
        // dequantSamp = (2*7+1)*8/2 = 60
        // prePredSamp = 500 - 60 = 440
        send_sample(4'b1111, 16'd440);
        
        // Test with negative code and small predictor
        load_state(16'd10, 7'd2); // stepIndex=2, stepSize=9
        // Code 1001 = -1
        // dequantSamp = (2*1+1)*9/2 = 13
        // prePredSamp = 10 - 13 = -3
        // Output should be 0 (clamped)
        send_sample(4'b1001, 16'd0);
        
        $display("PASS: [REQ_PREDICTION_CORRECTION]");
        $finish;
    end
    
    // Test 2: Add difference (sign bit = 0)
    initial begin
        // Wait for first test to complete
        #50;
        
        // Initialize
        apply_reset();
        
        // Load initial state
        load_state(16'd1000, 7'd0); // stepIndex=0, stepSize=7
        
        // Send code with sign bit 0 (e.g., 4'b0000 = +0)
        // dequantSamp = (2*0+1)*7/2 = 3
        // prePredSamp = 1000 + 3 = 1003
        send_sample(4'b0000, 16'd1003);
        
        // Test with larger positive code
        load_state(16'd500, 7'd1); // stepIndex=1, stepSize=8
        // Code 0111 = +7
        // dequantSamp = (2*7+1)*8/2 = 60
        // prePredSamp = 500 + 60 = 560
        send_sample(4'b0111, 16'd560);
        
        // Test with positive code and large predictor
        load_state(16'd32760, 7'd2); // stepIndex=2, stepSize=9
        // Code 0111 = +7
        // dequantSamp = (2*7+1)*9/2 = 67
        // prePredSamp = 32760 + 67 = 32827
        // Output should be 32767 (clamped)
        send_sample(4'b0111, 16'd32767);
        
        $display("PASS: [REQ_PREDICTION_CORRECTION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] Test timeout");
    end

endmodule
