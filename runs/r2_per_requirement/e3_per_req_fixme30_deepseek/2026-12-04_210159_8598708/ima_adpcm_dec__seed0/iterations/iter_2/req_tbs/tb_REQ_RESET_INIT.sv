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
    
    // Task to check reset state (only checks outputs, no stimulus)
    task check_reset_state(input integer test_id);
        // Check output signals
        if (outSamp !== 16'h0000)
            $fatal(1, "FAIL: [REQ_RESET_INIT] Test %0d: outSamp not cleared to zero, got %h", test_id, outSamp);
        
        if (outValid !== 1'b0)
            $fatal(1, "FAIL: [REQ_RESET_INIT] Test %0d: outValid not deasserted", test_id);
    endtask
    
    // Task to load non-zero state
    task load_state(input [15:0] pred, input [6:0] step);
        inStateLoad = 1;
        inPredictSamp = pred;
        inStepIndex = step;
        @(posedge clock);
        #1;
        inStateLoad = 0;
    endtask
    
    // Task to apply reset
    task apply_reset;
        reset = 1;
        @(posedge clock);
        #1;
    endtask
    
    // Task to release reset
    task release_reset;
        reset = 0;
        @(posedge clock);
        #1;
    endtask
    
    // Main test flow
    initial begin
        // Initialize all inputs
        inPCM = 4'b0000;
        inValid = 0;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'b0000000;
        inStateLoad = 0;
        reset = 0;
        
        // Wait for initial clock
        @(posedge clock);
        #1;
        
        // Test 1: Reset with non-zero state loaded beforehand
        load_state(16'h1234, 7'b0101010);
        apply_reset;
        check_reset_state(1);
        release_reset;
        
        // Test 2: Reset with different non-zero state
        load_state(16'hFFFF, 7'b1111111);
        apply_reset;
        check_reset_state(2);
        release_reset;
        
        // Test 3: Reset when already in reset state
        apply_reset;
        check_reset_state(3);
        release_reset;
        
        // All checks passed
        $display("PASS: [REQ_RESET_INIT]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_RESET_INIT] Test timeout");
    end

endmodule
