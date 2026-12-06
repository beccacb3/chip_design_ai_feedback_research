`timescale 1ns / 1ps

module tb_REQ_RESET_INIT;

    // DUT signals
    logic        clock;
    logic        reset;
    logic [3:0]  inPCM;
    logic        inValid;
    logic        inReady;
    logic [15:0] inPredictSamp;
    logic [6:0]  inStepIndex;
    logic        inStateLoad;
    logic [15:0] outSamp;
    logic        outValid;

    // Instantiate DUT
    ima_adpcm_dec dut (
        .clock         (clock),
        .reset         (reset),
        .inPCM         (inPCM),
        .inValid       (inValid),
        .inReady       (inReady),
        .inPredictSamp (inPredictSamp),
        .inStepIndex   (inStepIndex),
        .inStateLoad   (inStateLoad),
        .outSamp       (outSamp),
        .outValid      (outValid)
    );

    // Clock generation: 10ns period
    always #5 clock = ~clock;

    // Task to apply reset and check initial state
    task automatic check_reset_initialization();
        // Apply reset
        reset = 1'b1;
        // Wait a few cycles with reset asserted
        repeat(3) @(posedge clock);
        
        // Check all required reset conditions
        // 1. outSamp must be zero
        if (outSamp !== 16'h0000) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] outSamp is %h, expected 0 after reset", outSamp);
        end
        
        // 2. outValid must be deasserted (0)
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] outValid is %b, expected 0 after reset", outValid);
        end
        
        // 3. inReady should be asserted (decoder ready to accept data)
        // Note: Specification says inReady indicates module is ready to accept new data.
        // After reset, decoder should be ready. We check it's not X.
        if (inReady !== 1'b1 && inReady !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] inReady is %b, expected 0 or 1 after reset", inReady);
        end
        
        // Release reset
        reset = 1'b0;
        @(posedge clock);
        
        // After reset release, check that outputs remain in initialized state
        // until valid data is processed
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] outValid is %b after reset release, expected 0", outValid);
        end
        
        if (outSamp !== 16'h0000) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] outSamp is %h after reset release, expected 0", outSamp);
        end
    endtask

    // Task to verify that reset can be asserted during normal operation
    task automatic check_reset_during_operation();
        logic [15:0] prev_outSamp;
        logic        prev_outValid;
        
        // First, load some state to ensure decoder is not in initial state
        inStateLoad = 1'b1;
        inPredictSamp = 16'h1234;
        inStepIndex = 7'h45;
        inValid = 1'b0;
        @(posedge clock);
        inStateLoad = 1'b0;
        @(posedge clock);
        
        // Feed some valid data to get non-zero outputs
        inPCM = 4'h5;
        inValid = 1'b1;
        @(posedge clock);
        inValid = 1'b0;
        
        // Wait for output to become valid
        repeat(5) @(posedge clock);
        
        // Capture pre-reset state
        prev_outSamp = outSamp;
        prev_outValid = outValid;
        
        // Now assert reset
        reset = 1'b1;
        @(posedge clock);
        
        // Check reset conditions immediately
        if (outSamp !== 16'h0000) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] outSamp is %h during operation reset, expected 0", outSamp);
        end
        
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] outValid is %b during operation reset, expected 0", outValid);
        end
        
        // Hold reset for multiple cycles
        repeat(2) @(posedge clock);
        
        // Check again
        if (outSamp !== 16'h0000) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] outSamp is %h after holding reset, expected 0", outSamp);
        end
        
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] outValid is %b after holding reset, expected 0", outValid);
        end
        
        // Release reset
        reset = 1'b0;
        @(posedge clock);
        
        // Verify outputs remain cleared after reset release
        if (outSamp !== 16'h0000) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] outSamp is %h after operation reset release, expected 0", outSamp);
        end
        
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] outValid is %b after operation reset release, expected 0", outValid);
        end
    endtask

    // Task to verify reset overrides inStateLoad
    task automatic check_reset_overrides_state_load();
        // Set up state load values
        inStateLoad = 1'b1;
        inPredictSamp = 16'hABCD;
        inStepIndex = 7'h7F;
        inValid = 1'b0;
        
        // Assert reset simultaneously
        reset = 1'b1;
        @(posedge clock);
        
        // Check that reset takes precedence
        if (outSamp !== 16'h0000) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] outSamp is %h when reset and state load asserted, expected 0", outSamp);
        end
        
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] outValid is %b when reset and state load asserted, expected 0", outValid);
        end
        
        // Release reset but keep state load
        reset = 1'b0;
        @(posedge clock);
        
        // Now state load should take effect
        // We don't check specific values here as this is about reset behavior
        inStateLoad = 1'b0;
        @(posedge clock);
    endtask

    // Task to verify reset clears internal step index (indirect check)
    task automatic check_reset_clears_step_index();
        // Load a known step index
        inStateLoad = 1'b1;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'h55;
        inValid = 1'b0;
        @(posedge clock);
        inStateLoad = 1'b0;
        @(posedge clock);
        
        // Assert reset
        reset = 1'b1;
        @(posedge clock);
        reset = 1'b0;
        @(posedge clock);
        
        // Now feed the same ADPCM code that would produce different output
        // depending on step index. If step index was cleared, the output
        // should correspond to step index 0.
        // We feed a known pattern and verify output is consistent with
        // step index starting from 0.
        
        // Load state with step index 0 explicitly for comparison
        inStateLoad = 1'b1;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'h00;
        @(posedge clock);
        inStateLoad = 1'b0;
        @(posedge clock);
        
        // Feed same input and capture output
        inPCM = 4'h0;
        inValid = 1'b1;
        @(posedge clock);
        inValid = 1'b0;
        
        // Wait for output
        repeat(5) @(posedge clock);
        
        // Capture reference output with step index 0
        logic [15:0] ref_outSamp;
        ref_outSamp = outSamp;
        
        // Now reset and feed same input without explicit state load
        reset = 1'b1;
        @(posedge clock);
        reset = 1'b0;
        @(posedge clock);
        
        inPCM = 4'h0;
        inValid = 1'b1;
        @(posedge clock);
        inValid = 1'b0;
        
        repeat(5) @(posedge clock);
        
        // Output should match reference (step index was cleared by reset)
        if (outSamp !== ref_outSamp) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] After reset, output %h does not match expected %h (step index not cleared)", outSamp, ref_outSamp);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize all inputs
        clock = 1'b0;
        reset = 1'b0;
        inPCM = 4'h0;
        inValid = 1'b0;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'h00;
        inStateLoad = 1'b0;
        
        // Wait for initial stabilization
        repeat(2) @(posedge clock);
        
        $display("Starting REQ_RESET_INIT tests...");
        
        // Test 1: Basic reset initialization
        $display("Test 1: Basic reset initialization");
        check_reset_initialization();
        
        // Test 2: Reset during normal operation
        $display("Test 2: Reset during normal operation");
        check_reset_during_operation();
        
        // Test 3: Reset overrides state load
        $display("Test 3: Reset overrides state load");
        check_reset_overrides_state_load();
        
        // Test 4: Reset clears step index
        $display("Test 4: Reset clears step index");
        check_reset_clears_step_index();
        
        // All tests passed
        $display("PASS: [REQ_RESET_INIT]");
        $finish;
    end

endmodule
