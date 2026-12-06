`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET_INIT =====
module tb_REQ_RESET_INIT;
    reg __req_done = 1'b0;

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
    task automatic check_reset_initialization;
        // Apply reset
        reset = 1'b1;
        // Wait a few cycles with reset asserted
        repeat(3) @(posedge clock);

        // Check all required reset conditions
        // 1. outSamp must be zero
        if (outSamp !== 16'h0000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] outSamp is %h, expected 0 after reset", outSamp); end
        end

        // 2. outValid must be deasserted (0)
        if (outValid !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] outValid is %b, expected 0 after reset", outValid); end
        end

        // 3. inReady should be a known value (not X)
        if (inReady !== 1'b1 && inReady !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] inReady is %b, expected 0 or 1 after reset", inReady); end
        end

        // Release reset
        reset = 1'b0;
        @(posedge clock);

        // After reset release, check that outputs remain in initialized state
        // until valid data is processed
        if (outValid !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] outValid is %b after reset release, expected 0", outValid); end
        end

        if (outSamp !== 16'h0000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] outSamp is %h after reset release, expected 0", outSamp); end
        end
    endtask

    // Task to verify that reset can be asserted during normal operation
    task automatic check_reset_during_operation;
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

        // Now assert reset
        reset = 1'b1;
        @(posedge clock);

        // Check reset conditions immediately
        if (outSamp !== 16'h0000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] outSamp is %h during operation reset, expected 0", outSamp); end
        end

        if (outValid !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] outValid is %b during operation reset, expected 0", outValid); end
        end

        // Hold reset for multiple cycles
        repeat(2) @(posedge clock);

        // Check again
        if (outSamp !== 16'h0000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] outSamp is %h after holding reset, expected 0", outSamp); end
        end

        if (outValid !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] outValid is %b after holding reset, expected 0", outValid); end
        end

        // Release reset
        reset = 1'b0;
        @(posedge clock);

        // Verify outputs remain cleared after reset release
        if (outSamp !== 16'h0000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] outSamp is %h after operation reset release, expected 0", outSamp); end
        end

        if (outValid !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] outValid is %b after operation reset release, expected 0", outValid); end
        end
    endtask

    // Task to verify reset overrides inStateLoad
    task automatic check_reset_overrides_state_load;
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] outSamp is %h when reset and state load asserted, expected 0", outSamp); end
        end

        if (outValid !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] outValid is %b when reset and state load asserted, expected 0", outValid); end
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
    task automatic check_reset_clears_step_index;
        logic [15:0] ref_outSamp;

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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] After reset, output %h does not match expected %h (step index not cleared)", outSamp, ref_outSamp); end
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
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_PREDICTOR_INVALID =====
module tb_REQ_PREDICTOR_INVALID;
    reg __req_done = 1'b0;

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

    // Clock generation: 10ns period
    always #5 clock = ~clock;

    // Internal state tracking
    logic pred_valid_expected;

    // Task to apply reset
    task apply_reset();
        reset <= 1'b1;
        inValid <= 1'b0;
        inPCM <= 4'b0;
        inPredictSamp <= 16'b0;
        inStepIndex <= 7'b0;
        inStateLoad <= 1'b0;
        pred_valid_expected = 1'b0;
        @(posedge clock);
        reset <= 1'b0;
        @(posedge clock);
    endtask

    // Task to load initial state via inStateLoad
    task load_state(input [15:0] pred, input [6:0] step);
        inPredictSamp <= pred;
        inStepIndex <= step;
        inStateLoad <= 1'b1;
        @(posedge clock);
        inStateLoad <= 1'b0;
        // After state load, predValid should become 1
        pred_valid_expected = 1'b1;
        @(posedge clock);
    endtask

    // Task to provide a valid input sample
    task send_valid_input(input [3:0] sample);
        // Wait for inReady
        while (!inReady) begin
            @(posedge clock);
        end
        inPCM <= sample;
        inValid <= 1'b1;
        @(posedge clock);
        inValid <= 1'b0;
        // After valid input, predValid should be 1
        pred_valid_expected = 1'b1;
        @(posedge clock);
    endtask

    // Task to provide a cycle with no valid input
    task send_no_valid_input();
        inValid <= 1'b0;
        inPCM <= 4'b0;
        inStateLoad <= 1'b0;
        @(posedge clock);
        // After a cycle with no valid input, predValid should be 0
        pred_valid_expected = 1'b0;
    endtask

    // Check predValid indirectly through outValid behavior
    // The specification states: predValid indicates when predictor sample
    // has been updated and is valid for generating an output sample.
    // When predValid is cleared, no new output should be generated.
    // We can observe outValid: if predValid is 0, outValid should be 0
    // after the pipeline delay (1 cycle for output generation).
    task check_pred_valid_cleared();
        // After a cycle with no valid input, predValid should be 0
        // This means outValid should be 0 in the next cycle
        @(posedge clock);
        if (outValid !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outValid expected 0 when predValid is cleared, got %b", outValid); end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        clock = 1'b0;
        reset = 1'b1;
        inValid = 1'b0;
        inPCM = 4'b0;
        inPredictSamp = 16'b0;
        inStepIndex = 7'b0;
        inStateLoad = 1'b0;
        pred_valid_expected = 1'b0;

        // Apply reset
        repeat(2) @(posedge clock);
        reset <= 1'b0;
        @(posedge clock);

        // Test 1: After reset, no valid input -> predValid should be 0
        $display("Test 1: After reset, check predValid is cleared");
        send_no_valid_input();
        check_pred_valid_cleared();

        // Test 2: Load state, then no valid input -> predValid should be cleared
        $display("Test 2: After state load, then no valid input");
        load_state(16'h1234, 7'h10);
        // Now predValid is 1, send no valid input
        send_no_valid_input();
        check_pred_valid_cleared();

        // Test 3: Send valid input, then no valid input -> predValid should be cleared
        $display("Test 3: After valid input, then no valid input");
        load_state(16'h5678, 7'h20);
        send_valid_input(4'h5);
        // Now predValid is 1, send no valid input
        send_no_valid_input();
        check_pred_valid_cleared();

        // Test 4: Multiple cycles of no valid input
        $display("Test 4: Multiple cycles of no valid input");
        load_state(16'h0ABC, 7'h30);
        send_valid_input(4'hA);
        // Multiple no-valid cycles
        repeat(3) begin
            send_no_valid_input();
            check_pred_valid_cleared();
        end

        // Test 5: No valid input when neither reset nor inStateLoad is asserted
        // This is the core scenario: no_valid_input
        $display("Test 5: Core scenario - no_valid_input");
        // First establish a known state with predValid=1
        load_state(16'h4000, 7'h15);
        send_valid_input(4'h8);
        // Now ensure reset=0, inStateLoad=0, inValid=0
        reset <= 1'b0;
        inStateLoad <= 1'b0;
        inValid <= 1'b0;
        @(posedge clock);
        pred_valid_expected = 1'b0;
        check_pred_valid_cleared();

        // Test 6: Verify that predValid stays 0 across multiple cycles
        $display("Test 6: predValid stays 0 across multiple idle cycles");
        repeat(5) begin
            inValid <= 1'b0;
            inStateLoad <= 1'b0;
            reset <= 1'b0;
            @(posedge clock);
            pred_valid_expected = 1'b0;
            check_pred_valid_cleared();
        end

        // Test 7: After reset deassertion, no valid input
        $display("Test 7: After reset deassertion, no valid input");
        reset <= 1'b1;
        @(posedge clock);
        reset <= 1'b0;
        @(posedge clock);
        // Now no valid input
        send_no_valid_input();
        check_pred_valid_cleared();

        // All tests passed
        $display("PASS: [REQ_PREDICTOR_INVALID]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_OUTPUT_INVALID =====
module tb_REQ_OUTPUT_INVALID;
    reg __req_done = 1'b0;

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

    // Clock generation: 10ns period
    always #5 clock = ~clock;

    // Task to apply reset
    task automatic apply_reset();
        reset <= 1'b1;
        inValid <= 1'b0;
        inPCM <= 4'h0;
        inPredictSamp <= 16'h0000;
        inStepIndex <= 7'h00;
        inStateLoad <= 1'b0;
        @(posedge clock);
        reset <= 1'b0;
        @(posedge clock);
    endtask

    // Task to load initial state
    task automatic load_state(input [15:0] pred, input [6:0] step);
        inStateLoad <= 1'b1;
        inPredictSamp <= pred;
        inStepIndex <= step;
        @(posedge clock);
        inStateLoad <= 1'b0;
        inPredictSamp <= 16'h0000;
        inStepIndex <= 7'h00;
        @(posedge clock);
    endtask

    // Task to send a single ADPCM sample and wait for output
    task automatic send_sample(input [3:0] sample);
        // Wait for inReady
        while (!inReady) begin
            @(posedge clock);
        end
        inValid <= 1'b1;
        inPCM <= sample;
        @(posedge clock);
        inValid <= 1'b0;
        inPCM <= 4'h0;
        // Wait for outValid
        while (!outValid) begin
            @(posedge clock);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize clock
        clock = 1'b0;

        // Apply reset
        apply_reset();

        // ------------------------------------------------------------
        // Test: no_predictor_no_output
        // Description: When the predictor valid flag is not set (and reset is not asserted),
        //              the output valid flag is cleared, indicating that no new output sample
        //              is available.
        // ------------------------------------------------------------

        // After reset, outValid should be 0 (predictor not valid)
        if (outValid !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] After reset, outValid should be 0, got %b", outValid); end
        end

        // Load initial state to make predictor valid
        load_state(16'h0000, 7'h00);

        // After state load, predictor should be valid, but no output yet (outValid still 0)
        if (outValid !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] After state load, outValid should still be 0, got %b", outValid); end
        end

        // Send one sample to generate an output and make predictor valid
        send_sample(4'h0);

        // After sending a sample, outValid should be 1 (predictor valid and output generated)
        if (outValid !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] After first sample, outValid should be 1, got %b", outValid); end
        end

        // Now outValid should go back to 0 on the next cycle (no new output)
        @(posedge clock);
        if (outValid !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] After output consumed, outValid should be 0, got %b", outValid); end
        end

        // Send another sample to confirm outValid toggles correctly
        send_sample(4'h1);

        if (outValid !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] After second sample, outValid should be 1, got %b", outValid); end
        end

        @(posedge clock);
        if (outValid !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] After second output consumed, outValid should be 0, got %b", outValid); end
        end

        // Test: without sending new sample, outValid stays 0
        repeat (5) begin
            @(posedge clock);
            if (outValid !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] Without new input, outValid should remain 0, got %b at time %t", outValid, $time); end
            end
        end

        // Test: reset while predictor is valid
        send_sample(4'h2);
        if (outValid !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] After third sample, outValid should be 1, got %b", outValid); end
        end

        // Apply reset
        reset <= 1'b1;
        @(posedge clock);
        reset <= 1'b0;
        @(posedge clock);

        // After reset, outValid should be 0
        if (outValid !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] After reset during valid predictor, outValid should be 0, got %b", outValid); end
        end

        // All checks passed
        $display("PASS: [REQ_OUTPUT_INVALID]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module ima_adpcm_dec_combined_tb;
    tb_REQ_RESET_INIT u_REQ_RESET_INIT();
    tb_REQ_PREDICTOR_INVALID u_REQ_PREDICTOR_INVALID();
    tb_REQ_OUTPUT_INVALID u_REQ_OUTPUT_INVALID();

    initial begin
        wait (u_REQ_RESET_INIT.__req_done && u_REQ_PREDICTOR_INVALID.__req_done && u_REQ_OUTPUT_INVALID.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
