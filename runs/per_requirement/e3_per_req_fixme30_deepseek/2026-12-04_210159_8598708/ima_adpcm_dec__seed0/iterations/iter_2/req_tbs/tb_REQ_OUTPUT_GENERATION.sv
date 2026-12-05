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
    
    // Function to get step size from IMA ADPCM table
    function automatic int get_step_size(input [6:0] index);
        case (index)
            0: get_step_size = 7;
            1: get_step_size = 8;
            2: get_step_size = 9;
            3: get_step_size = 10;
            4: get_step_size = 11;
            5: get_step_size = 12;
            6: get_step_size = 13;
            7: get_step_size = 14;
            8: get_step_size = 16;
            9: get_step_size = 17;
            10: get_step_size = 19;
            11: get_step_size = 21;
            12: get_step_size = 23;
            13: get_step_size = 25;
            14: get_step_size = 28;
            15: get_step_size = 31;
            default: get_step_size = 7;
        endcase
    endfunction
    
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
        int code_low;
        begin
            step_size = get_step_size(step_idx);
            sign = (code[3] == 1) ? -1 : 1;
            code_low = code[2:0];
            delta = ((2 * code_low + 1) * step_size) / 4;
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
        
        // Wait for output to be generated
        wait(outValid === 1);
        #1;
        if (outSamp !== 16'h7FFF) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Positive overflow not saturated to 0x7FFF, got %04h", outSamp);
        end
        
        // Test 2: output_normal
        // Load state with mid-range predictor
        load_state(16'h1000, 7'd0);
        
        // Send code 0 (0000) which should produce small positive delta
        send_sample(4'b0000);
        
        // Wait for output to be generated
        wait(outValid === 1);
        #1;
        // Expected output: predictor + (2*0+1)*7/4 = 0x1000 + 1 = 0x1001
        if (outSamp !== 16'h1001) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Normal output mismatch, expected 0x1001, got %04h", outSamp);
        end
        
        // Test 3: negative overflow
        // Load state with predictor near min negative value
        load_state(16'h8000, 7'd0);
        
        // Send code 8 (1000) which should cause maximum negative adjustment
        send_sample(4'b1000);
        
        // Wait for output to be generated
        wait(outValid === 1);
        #1;
        if (outSamp !== 16'h8000) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Negative overflow not saturated to 0x8000, got %04h", outSamp);
        end
        
        // Test 4: normal output with negative value
        load_state(16'hF000, 7'd0);
        
        // Send code 0 (0000) which should produce small positive delta
        send_sample(4'b0000);
        
        // Wait for output to be generated
        wait(outValid === 1);
        #1;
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
