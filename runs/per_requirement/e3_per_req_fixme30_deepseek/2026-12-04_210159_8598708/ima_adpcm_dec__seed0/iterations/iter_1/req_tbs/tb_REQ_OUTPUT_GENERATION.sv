module tb_REQ_OUTPUT_GENERATION;
    // Clock and reset
    logic clock;
    logic reset;
    
    // DUT interface signals
    logic [3:0] inPCM;
    logic inValid;
    logic inReady;
    logic [15:0] inPredictSamp;
    logic [6:0] inStepIndex;
    logic inStateLoad;
    logic [15:0] outSamp;
    logic outValid;
    
    // IMA ADPCM step size table (standard table, first 16 entries)
    localparam int STEP_TABLE[16] = '{
        7, 8, 9, 10, 11, 12, 13, 14,
        16, 17, 19, 21, 23, 25, 28, 31
    };
    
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
    
    // Task to load initial state
    task automatic load_state(input [15:0] pred, input [6:0] step_idx);
        begin
            @(negedge clock);
            inStateLoad = 1;
            inPredictSamp = pred;
            inStepIndex = step_idx;
            inValid = 0;
            inPCM = 4'b0000;
            @(negedge clock);
            inStateLoad = 0;
        end
    endtask
    
    // Task to send one ADPCM sample
    task automatic send_sample(input [3:0] pcm);
        begin
            @(negedge clock);
            inValid = 1;
            inPCM = pcm;
            @(negedge clock);
            inValid = 0;
        end
    endtask
    
    // Function to compute expected output for a given code and step index
    function automatic [15:0] compute_expected(input [3:0] code, input [6:0] step_idx, input [15:0] predictor);
        int step_size;
        int delta;
        int temp;
        int sign;
        begin
            step_size = STEP_TABLE[step_idx];
            sign = (code[3] == 1) ? -1 : 1;
            delta = ((2 * code[2:0] + 1) * step_size) / 4;
            temp = predictor + sign * delta;
            // Saturate to 16-bit range
            if (temp > 32767)
                temp = 32767;
            else if (temp < -32768)
                temp = -32768;
            compute_expected = temp[15:0];
        end
    endfunction
    
    // Test sequence
    initial begin
        // Initialize signals
        reset = 1;
        inPCM = 4'b0000;
        inValid = 0;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'd0;
        inStateLoad = 0;
        
        // Release reset
        @(negedge clock);
        reset = 0;
        
        // Test 1: output_positive_overflow
        // Load state with predictor near max positive value
        load_state(16'h7FFF, 7'd0);
        
        // Send code 7 (0111) which should cause maximum positive adjustment
        send_sample(4'b0111);
        
        // Check output after processing
        @(posedge clock);
        #1;
        if (outValid !== 1) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] outValid not set after sample processing");
        end
        if (outSamp !== 16'h7FFF) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Positive overflow not saturated to 0x7FFF, got %04h", outSamp);
        end
        
        // Test 2: output_normal
        // Load state with mid-range predictor
        load_state(16'h1000, 7'd0);
        
        // Send code 0 (0000) which should produce small positive delta
        send_sample(4'b0000);
        
        // Check output after processing
        @(posedge clock);
        #1;
        if (outValid !== 1) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] outValid not set for normal output");
        end
        // Expected output: predictor + (2*0+1)*7/4 = 0x1000 + 1 = 0x1001
        if (outSamp !== 16'h1001) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Normal output mismatch, expected 0x1001, got %04h", outSamp);
        end
        
        // Test 3: negative overflow
        // Load state with predictor near min negative value
        load_state(16'h8000, 7'd0);
        
        // Send code 8 (1000) which should cause maximum negative adjustment
        send_sample(4'b1000);
        
        // Check output after processing
        @(posedge clock);
        #1;
        if (outValid !== 1) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] outValid not set for negative overflow test");
        end
        if (outSamp !== 16'h8000) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Negative overflow not saturated to 0x8000, got %04h", outSamp);
        end
        
        // Test 4: normal output with negative value
        load_state(16'hF000, 7'd0);
        
        // Send code 0 (0000) which should produce small positive delta
        send_sample(4'b0000);
        
        // Check output after processing
        @(posedge clock);
        #1;
        if (outValid !== 1) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] outValid not set for negative normal output");
        end
        // Expected output: 0xF000 + 1 = 0xF001 (no overflow)
        if (outSamp !== 16'hF001) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Negative normal output mismatch, expected 0xF001, got %04h", outSamp);
        end
        
        // Test 5: output_valid not set when reset is asserted
        reset = 1;
        @(negedge clock);
        #1;
        if (outValid !== 0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] outValid should be 0 during reset");
        end
        reset = 0;
        
        $display("PASS: [REQ_OUTPUT_GENERATION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Test timeout");
    end
    
endmodule
