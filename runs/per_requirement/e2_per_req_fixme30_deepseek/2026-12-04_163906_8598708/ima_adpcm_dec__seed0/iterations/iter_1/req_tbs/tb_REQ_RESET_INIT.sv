module tb_REQ_RESET_INIT;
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
    
    // Task to check reset state
    task check_reset_state;
        input string test_name;
        begin
            @(negedge clock);
            if (outSamp !== 16'h0000) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] %s - outSamp not cleared to zero. Got %0d", test_name, outSamp);
            end
            if (outValid !== 0) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] %s - outValid not deasserted. Got %0b", test_name, outValid);
            end
        end
    endtask
    
    // Task to apply reset
    task apply_reset;
        input int cycles;
        begin
            reset = 1;
            repeat (cycles) @(negedge clock);
            reset = 0;
            @(negedge clock);
        end
    endtask
    
    // Task to load state
    task load_state;
        input [15:0] pred_samp;
        input [6:0] step_idx;
        begin
            inPredictSamp = pred_samp;
            inStepIndex = step_idx;
            inStateLoad = 1;
            @(negedge clock);
            inStateLoad = 0;
            @(negedge clock);
        end
    endtask
    
    // Task to send input sample
    task send_sample;
        input [3:0] pcm_code;
        begin
            inPCM = pcm_code;
            inValid = 1;
            @(negedge clock);
            inValid = 0;
            @(negedge clock);
        end
    endtask
    
    // Test procedure
    initial begin
        // Initialize inputs
        inPCM = 4'b0000;
        inValid = 0;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'b0000000;
        inStateLoad = 0;
        reset = 0;
        
        // Wait for initial stabilization
        @(negedge clock);
        
        // Test 1: Basic reset state
        apply_reset(2);
        check_reset_state("Basic reset");
        
        // Test 2: Reset after loading non-zero state
        load_state(16'h1234, 7'b0101010);
        apply_reset(2);
        check_reset_state("Reset after state load");
        
        // Test 3: Verify step index cleared by checking decoding with code 0000
        // After reset, step index should be 0, step size = 7
        // For code 0000: diff = 0, predictor = 0, outSamp = 0
        send_sample(4'b0000);
        if (outSamp !== 16'h0000) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] Decoding code 0000 after reset. Expected 0, got %0d", outSamp);
        end
        if (outValid !== 1) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] outValid should be 1 after valid input. Got %0b", outValid);
        end
        
        // Test 4: Verify step index cleared by checking decoding with code 0001
        // After reset, step index = 0, step size = 7
        // For code 0001: diff = stepSize/4 + stepSize/8 = 7/4 + 7/8 = 1 + 0 = 1
        // predictor = 0 + 1 = 1, outSamp = 1
        send_sample(4'b0001);
        if (outSamp !== 16'h0001) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] Decoding code 0001 after reset. Expected 1, got %0d", outSamp);
        end
        if (outValid !== 1) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] outValid should be 1 after valid input. Got %0b", outValid);
        end
        
        // Test 5: Reset with inStateLoad asserted
        reset = 1;
        inStateLoad = 1;
        inPredictSamp = 16'hFFFF;
        inStepIndex = 7'b1111111;
        @(negedge clock);
        @(negedge clock);
        check_reset_state("Reset with state load");
        reset = 0;
        inStateLoad = 0;
        @(negedge clock);
        
        // Test 6: Reset with inValid asserted
        reset = 1;
        inValid = 1;
        inPCM = 4'b1111;
        @(negedge clock);
        @(negedge clock);
        check_reset_state("Reset with valid input");
        reset = 0;
        inValid = 0;
        @(negedge clock);
        
        // Test 7: Verify no output without input after reset
        repeat (3) @(negedge clock);
        if (outValid !== 0) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] Unexpected outValid after reset without input. Got %0b", outValid);
        end
        
        // Test 8: Verify reset clears predictor by checking first output after reset
        // Load non-zero state, reset, then send code 0000
        load_state(16'h7FFF, 7'b1111111);
        apply_reset(2);
        send_sample(4'b0000);
        if (outSamp !== 16'h0000) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] Predictor not cleared after reset. Got outSamp=%0d", outSamp);
        end
        
        // Clean up
        reset = 0;
        inValid = 0;
        inStateLoad = 0;
        inPCM = 4'b0000;
        
        // Final check
        repeat (2) @(negedge clock);
        if (outValid !== 0) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] Unexpected outValid at end of test. Got %0b", outValid);
        end
        
        $display("PASS: [REQ_RESET_INIT]");
        $finish;
    end
    
    // Monitor for unexpected behavior during reset
    always @(posedge clock) begin
        if (reset && (outSamp !== 16'h0000 || outValid !== 0)) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] Outputs not in reset state while reset is asserted");
        end
    end
    
endmodule
