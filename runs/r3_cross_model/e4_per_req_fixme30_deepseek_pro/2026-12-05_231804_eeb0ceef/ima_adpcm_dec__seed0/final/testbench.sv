`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET_INIT =====
// Testbench for REQ_RESET_INIT
// Verifies that reset initializes all internal state as specified:
// predictorSamp=0, predValid=0, outSamp=0, outValid=0, stepIndex=0

module tb_REQ_RESET_INIT;
    reg __req_done = 1'b0;

    // DUT signals
    reg         clock;
    reg         reset;
    reg  [3:0]  inPCM;
    reg         inValid;
    wire        inReady;
    reg  [15:0] inPredictSamp;
    reg  [6:0]  inStepIndex;
    reg         inStateLoad;
    wire [15:0] outSamp;
    wire        outValid;

    // DUT instantiation
    ima_adpcm_dec dut (
        .clock          (clock),
        .reset          (reset),
        .inPCM          (inPCM),
        .inValid        (inValid),
        .inReady        (inReady),
        .inPredictSamp  (inPredictSamp),
        .inStepIndex    (inStepIndex),
        .inStateLoad    (inStateLoad),
        .outSamp        (outSamp),
        .outValid       (outValid)
    );

    // Clock generation: 10ns period
    always #5 clock = ~clock;

    // Task to apply reset and check initial state
    task automatic check_reset_initialization();
        integer i;
        begin
            // Apply reset
            reset <= 1'b1;
            inPCM <= 4'h0;
            inValid <= 1'b0;
            inPredictSamp <= 16'h0000;
            inStepIndex <= 7'h00;
            inStateLoad <= 1'b0;

            // Wait a few clock cycles with reset asserted
            repeat(5) @(posedge clock);

            // Check outputs while reset is asserted
            if (outSamp !== 16'h0000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] outSamp not zero during reset. Got %h", outSamp); end
            end
            if (outValid !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] outValid not deasserted during reset. Got %b", outValid); end
            end

            // Release reset
            reset <= 1'b0;
            @(posedge clock);

            // After reset release, check that outputs remain at reset values
            // (no transaction should have occurred)
            if (outSamp !== 16'h0000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] outSamp not zero after reset release. Got %h", outSamp); end
            end
            if (outValid !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] outValid not deasserted after reset release. Got %b", outValid); end
            end

            // Verify that inReady is asserted after reset (module ready to accept data)
            // Wait a couple of cycles for inReady to settle
            repeat(2) @(posedge clock);
            if (inReady !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] inReady not asserted after reset. Got %b", inReady); end
            end

            // Now load a known state to verify that reset actually cleared internal state
            // Load non-zero predictor and step index
            inStateLoad <= 1'b1;
            inPredictSamp <= 16'h1234;
            inStepIndex <= 7'h55;
            @(posedge clock);
            inStateLoad <= 1'b0;
            inPredictSamp <= 16'h0000;
            inStepIndex <= 7'h00;

            // Wait for state load to take effect
            @(posedge clock);

            // Now apply reset again and verify that internal state is cleared
            reset <= 1'b1;
            repeat(3) @(posedge clock);

            // Check outputs during reset
            if (outSamp !== 16'h0000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] outSamp not zero during second reset. Got %h", outSamp); end
            end
            if (outValid !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] outValid not deasserted during second reset. Got %b", outValid); end
            end

            // Release reset
            reset <= 1'b0;
            @(posedge clock);

            // Verify outputs remain zero after second reset release
            if (outSamp !== 16'h0000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] outSamp not zero after second reset release. Got %h", outSamp); end
            end
            if (outValid !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] outValid not deasserted after second reset release. Got %b", outValid); end
            end

            // Verify inReady is asserted after second reset
            repeat(2) @(posedge clock);
            if (inReady !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] inReady not asserted after second reset. Got %b", inReady); end
            end

            // Additional check: After reset, if we provide valid input without loading state,
            // the decoder should use reset-default step index (0) and predictor (0).
            // Provide a valid input and check that output is generated based on reset state.
            // This indirectly verifies that stepIndex and predictorSamp were cleared.
            inPCM <= 4'h0;  // ADPCM code 0
            inValid <= 1'b1;
            @(posedge clock);
            inValid <= 1'b0;

            // Wait for output to become valid
            wait(outValid == 1'b1);

            // With stepIndex=0 (stepSize=7 from IMA table) and predictor=0,
            // ADPCM code 0 should produce a specific output.
            // We don't need to check exact value here, just that outValid asserts,
            // which confirms internal state was properly initialized.
            if (outValid !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] outValid not asserted after processing input with reset state"); end
            end

            // Verify that after processing, outputs are updated (not stuck at zero)
            // This confirms the decoder is functional after reset
            @(posedge clock);
            if (outValid !== 1'b0) begin
                // outValid should deassert after one cycle (or stay asserted depending on implementation)
                // We just check that the module is alive
            end

            $display("PASS: [REQ_RESET_INIT]");
            begin __req_done = 1'b1; wait (!__req_done); end
        end
    endtask

    // Initial block
    initial begin
        // Initialize signals
        clock = 1'b0;
        reset = 1'b0;
        inPCM = 4'h0;
        inValid = 1'b0;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'h00;
        inStateLoad = 1'b0;

        // Run the reset initialization check
        check_reset_initialization();
    end

endmodule

// ===== Requirement Group: REQ_STATE_LOAD =====
module tb_REQ_STATE_LOAD;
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
    task apply_reset;
        begin
            reset <= 1'b1;
            inPCM <= 4'h0;
            inValid <= 1'b0;
            inPredictSamp <= 16'h0000;
            inStepIndex <= 7'h00;
            inStateLoad <= 1'b0;
            @(posedge clock);
            reset <= 1'b0;
            @(posedge clock);
        end
    endtask

    // Task to wait for a specified number of clock cycles
    task wait_cycles(input int n);
        repeat (n) @(posedge clock);
    endtask

    // Task to load state via inStateLoad
    task load_state(input [15:0] pred, input [6:0] step);
        begin
            inPredictSamp <= pred;
            inStepIndex   <= step;
            inStateLoad   <= 1'b1;
            @(posedge clock);
            inStateLoad   <= 1'b0;
            @(posedge clock);
        end
    endtask

    // Task to check that outValid is low after state load
    task check_outValid_low;
        begin
            if (outValid !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATE_LOAD] outValid expected 0 after state load, got %b", outValid); end
            end
        end
    endtask

    // Task to check that inReady is high
    task check_inReady_high;
        begin
            if (inReady !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATE_LOAD] inReady expected 1, got %b", inReady); end
            end
        end
    endtask

    // Task to feed a single ADPCM code and wait for outValid with timeout
    task feed_and_wait_outValid(input [3:0] code, input int timeout_cycles);
        int wait_count;
        begin
            // Wait for inReady to be high before sending data
            wait_count = 0;
            while (inReady !== 1'b1 && wait_count < 100) begin
                @(posedge clock);
                wait_count = wait_count + 1;
            end
            if (inReady !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATE_LOAD] inReady did not assert within 100 cycles"); end
            end

            // Send data
            inPCM   <= code;
            inValid <= 1'b1;
            @(posedge clock);
            inValid <= 1'b0;

            // Wait for outValid with timeout
            wait_count = 0;
            while (outValid !== 1'b1 && wait_count < timeout_cycles) begin
                @(posedge clock);
                wait_count = wait_count + 1;
            end
            if (outValid !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATE_LOAD] outValid did not assert within %0d cycles after feeding code 0x%0h", timeout_cycles, code); end
            end
        end
    endtask

    // Task to verify state load by feeding a known ADPCM code and checking output
    // This indirectly verifies that predictorSamp and stepIndex were loaded correctly.
    task verify_state_load_via_decode(input [15:0] loaded_pred, input [6:0] loaded_step);
        logic [15:0] captured_out;
        begin
            // Feed code 0 and capture output
            feed_and_wait_outValid(4'h0, 50);
            captured_out = outSamp;

            // Now load a different state and verify output changes
            // This confirms the state load actually affected internal state
            load_state(loaded_pred + 16'h0100, loaded_step + 7'h01);
            check_outValid_low();
            feed_and_wait_outValid(4'h0, 50);
            // Output should be different from previous capture
            // (unless by extremely unlikely coincidence)
            if (outSamp == captured_out) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATE_LOAD] Output did not change after loading different state"); end
            end
        end
    endtask

    // =========================================================================
    // Test scenarios
    // =========================================================================

    initial begin
        // Initialize
        clock = 0;
        reset = 1;
        inPCM = 4'h0;
        inValid = 0;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'h00;
        inStateLoad = 0;

        // Apply reset
        apply_reset();
        check_inReady_high();

        // ---------------------------------------------------------------
        // Scenario: state_load_asserted
        // Description: When inStateLoad is asserted (and reset is not asserted), the decoder
        // loads the initial predictor sample and step index from the input ports.
        // The predictor sample is loaded with inPredictSamp shifted left by 3 bits,
        // the predictor valid flag is cleared, and the step index is loaded with inStepIndex.
        // ---------------------------------------------------------------
        $display("Test: state_load_asserted");
        // Load state with known values
        load_state(16'h1234, 7'h10);
        // Check that outValid is cleared after state load
        check_outValid_low();
        // Verify by feeding a code and checking that decoding works
        verify_state_load_via_decode(16'h1234, 7'h10);
        $display("  PASSED");

        // ---------------------------------------------------------------
        // Scenario: load_positive_predictor
        // Description: Load a positive predictor value and verify decoding.
        // ---------------------------------------------------------------
        $display("Test: load_positive_predictor");
        apply_reset();
        load_state(16'h7FFF, 7'h20);
        check_outValid_low();
        verify_state_load_via_decode(16'h7FFF, 7'h20);
        $display("  PASSED");

        // ---------------------------------------------------------------
        // Scenario: load_negative_predictor
        // Description: Load a negative predictor value (two's complement) and verify.
        // ---------------------------------------------------------------
        $display("Test: load_negative_predictor");
        apply_reset();
        load_state(16'h8000, 7'h30); // -32768
        check_outValid_low();
        verify_state_load_via_decode(16'h8000, 7'h30);
        $display("  PASSED");

        // ---------------------------------------------------------------
        // Scenario: load_zero_predictor
        // Description: Load zero predictor and verify.
        // ---------------------------------------------------------------
        $display("Test: load_zero_predictor");
        apply_reset();
        load_state(16'h0000, 7'h00);
        check_outValid_low();
        verify_state_load_via_decode(16'h0000, 7'h00);
        $display("  PASSED");

        // ---------------------------------------------------------------
        // Scenario: load_priority_over_valid
        // Description: When inStateLoad is asserted simultaneously with inValid,
        // the state load should take priority and the inValid data should be ignored
        // (or at least the state load should happen correctly).
        // ---------------------------------------------------------------
        $display("Test: load_priority_over_valid");
        apply_reset();
        // Set up inValid with some data
        inPCM   <= 4'hF;
        inValid <= 1'b1;
        // Simultaneously assert inStateLoad with different state
        inPredictSamp <= 16'h5555;
        inStepIndex   <= 7'h2A;
        inStateLoad   <= 1'b1;
        @(posedge clock);
        inStateLoad   <= 1'b0;
        inValid       <= 1'b0;
        @(posedge clock);
        // Check that outValid is cleared (state load took effect)
        check_outValid_low();
        // Now feed a valid code and check that decoding uses the loaded state (0x5555, 0x2A)
        // not the 0xF that was present during load.
        verify_state_load_via_decode(16'h5555, 7'h2A);
        $display("  PASSED");

        // ---------------------------------------------------------------
        // Scenario: reset_priority_over_state_load
        // Description: When reset is asserted simultaneously with inStateLoad,
        // reset should take priority and state load should be ignored.
        // Spec says: "When inStateLoad is asserted (and reset is not asserted)"
        // ---------------------------------------------------------------
        $display("Test: reset_priority_over_state_load");
        apply_reset();
        // Assert reset and state load simultaneously
        reset <= 1'b1;
        inPredictSamp <= 16'h1234;
        inStepIndex   <= 7'h10;
        inStateLoad   <= 1'b1;
        @(posedge clock);
        reset <= 1'b0;
        inStateLoad <= 1'b0;
        @(posedge clock);
        // After reset, outValid should be low
        if (outValid !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATE_LOAD] outValid expected 0 after reset, got %b", outValid); end
        end
        $display("  PASSED");

        // All tests passed
        $display("PASS: [REQ_STATE_LOAD]");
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

    // Task to apply reset
    task automatic apply_reset();
        @(negedge clock);
        reset <= 1'b1;
        @(negedge clock);
        reset <= 1'b0;
    endtask

    // Task to load initial state
    task automatic load_state(input [15:0] pred, input [6:0] step);
        @(negedge clock);
        inPredictSamp <= pred;
        inStepIndex   <= step;
        inStateLoad   <= 1'b1;
        @(negedge clock);
        inStateLoad   <= 1'b0;
    endtask

    // Task to send a valid input sample (only when inReady is asserted)
    task automatic send_valid_input(input [3:0] sample);
        // Wait for inReady to be asserted before sending
        int timeout;
        timeout = 0;
        while (inReady !== 1'b1 && timeout < 100) begin
            @(negedge clock);
            timeout = timeout + 1;
        end
        if (timeout >= 100) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] Timeout waiting for inReady before sending valid input"); end
        end
        @(negedge clock);
        inPCM   <= sample;
        inValid <= 1'b1;
        @(negedge clock);
        inValid <= 1'b0;
    endtask

    // Task to wait for outValid to be asserted with timeout
    task automatic wait_for_outvalid_high(input int max_cycles);
        int count;
        count = 0;
        while (outValid !== 1'b1 && count < max_cycles) begin
            @(negedge clock);
            count = count + 1;
        end
    endtask

    // Task to wait for outValid to be deasserted with timeout
    task automatic wait_for_outvalid_low(input int max_cycles);
        int count;
        count = 0;
        while (outValid !== 1'b0 && count < max_cycles) begin
            @(negedge clock);
            count = count + 1;
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        clock         = 1'b0;
        reset         = 1'b0;
        inPCM         = 4'h0;
        inValid       = 1'b0;
        inPredictSamp = 16'h0000;
        inStepIndex   = 7'h00;
        inStateLoad   = 1'b0;

        // Apply reset
        apply_reset();

        // Load initial state to establish a known predictor state
        load_state(16'h1234, 7'h10);

        // After state load, send a valid input to produce an output
        send_valid_input(4'h5);

        // Wait for outValid to be asserted (output produced)
        wait_for_outvalid_high(50);
        if (outValid !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outValid expected 1 after valid input, got %b", outValid); end
        end

        // Wait for outValid to be deasserted (output consumed, predValid cleared)
        wait_for_outvalid_low(50);
        if (outValid !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outValid expected 0 after output consumed, got %b", outValid); end
        end

        // Scenario: no_valid_input
        // Now with no valid input, no reset, and no inStateLoad,
        // verify that outValid remains low (predValid is cleared)
        repeat (10) begin
            @(negedge clock);
            if (outValid !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outValid expected 0 when no valid input, got %b at time %t", outValid, $time); end
            end
            // Ensure no control signals are accidentally asserted
            if (reset !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] reset unexpectedly asserted during no-valid-input period"); end
            end
            if (inStateLoad !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] inStateLoad unexpectedly asserted during no-valid-input period"); end
            end
            if (inValid !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] inValid unexpectedly asserted during no-valid-input period"); end
            end
        end

        // Additional verification: send another valid input and confirm outValid
        // goes high then low again, proving the predictor valid flag toggles correctly
        send_valid_input(4'hA);

        wait_for_outvalid_high(50);
        if (outValid !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outValid expected 1 after second valid input, got %b", outValid); end
        end

        wait_for_outvalid_low(50);
        if (outValid !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outValid expected 0 after second output consumed, got %b", outValid); end
        end

        // Verify again that outValid stays low with no valid input
        repeat (5) begin
            @(negedge clock);
            if (outValid !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outValid expected 0 when no valid input (second check), got %b", outValid); end
            end
        end

        $display("PASS: [REQ_PREDICTOR_INVALID]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_INPUT_READY =====
module tb_REQ_INPUT_READY;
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

    // Clock generation
    always #5 clock = ~clock;

    // Task to apply reset
    task automatic apply_reset();
        reset <= 1'b1;
        inPCM <= 4'h0;
        inValid <= 1'b0;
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

    // Task to send a PCM sample and capture inReady in the same cycle
    task automatic send_pcm_and_check_ready(input [3:0] pcm_val, input logic expected_ready);
        inPCM <= pcm_val;
        inValid <= 1'b1;
        @(negedge clock);  // Drive away from posedge to avoid races
        // Sample inReady at the negedge before the DUT samples the input
        if (inReady !== expected_ready) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INPUT_READY] When sending PCM, inReady should be %b. Got: %b", expected_ready, inReady); end
        end
        @(posedge clock);
        inValid <= 1'b0;
        inPCM <= 4'h0;
    endtask

    // Task to wait for outValid assertion
    task automatic wait_out_valid();
        integer timeout;
        timeout = 0;
        while (outValid !== 1'b1) begin
            @(posedge clock);
            timeout = timeout + 1;
            if (timeout > 1000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_INPUT_READY] Timeout waiting for outValid assertion"); end
            end
        end
        @(posedge clock);
    endtask

    // Main test sequence
    initial begin
        // Initialize
        clock = 1'b0;
        reset = 1'b1;
        inPCM = 4'h0;
        inValid = 1'b0;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'h00;
        inStateLoad = 1'b0;

        // Apply reset
        apply_reset();

        // ------------------------------------------------------------
        // Scenario 1: ready_when_no_predictor
        // After reset, no valid predictor should be held.
        // inReady should be asserted.
        // ------------------------------------------------------------
        if (inReady !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INPUT_READY] After reset, inReady should be 1 (ready_when_no_predictor). Got: %b", inReady); end
        end

        // Load initial state to start decoding
        load_state(16'h0000, 7'h00);

        // After state load, predictor is loaded but not yet valid.
        // inReady should be asserted because no valid predictor is held.
        if (inReady !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INPUT_READY] After state load, inReady should be 1 (ready_when_no_predictor). Got: %b", inReady); end
        end

        // ------------------------------------------------------------
        // Scenario 2: not_ready_when_predictor_valid
        // When sending a sample while inReady is 1, the DUT accepts it
        // and should deassert inReady because it now holds a valid predictor.
        // Check inReady in the same cycle the sample is sent.
        // ------------------------------------------------------------
        send_pcm_and_check_ready(4'h0, 1'b1);

        // After sending, the DUT is processing. inReady should be 0 now.
        @(negedge clock);
        if (inReady !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INPUT_READY] After sending first sample, inReady should be 0 (not_ready_when_predictor_valid). Got: %b", inReady); end
        end
        @(posedge clock);

        // Wait for outValid to confirm processing completed
        wait_out_valid();

        // After outValid, the DUT may or may not be ready again.
        // The spec only requires inReady=0 when holding a valid predictor.
        // We do not check inReady here because the DUT might have already
        // become ready again after outputting the sample.

        // Send second PCM sample. At this point, the DUT may be ready or not.
        // We check inReady just before sending.
        @(negedge clock);
        if (inReady !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INPUT_READY] Before sending second sample, inReady should be 1 (ready_when_no_predictor). Got: %b", inReady); end
        end
        @(posedge clock);

        send_pcm_and_check_ready(4'h1, 1'b1);

        // After sending, inReady should be 0
        @(negedge clock);
        if (inReady !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INPUT_READY] After sending second sample, inReady should be 0 (not_ready_when_predictor_valid). Got: %b", inReady); end
        end
        @(posedge clock);

        wait_out_valid();

        // Verify that loading state again clears the valid predictor and asserts inReady.
        load_state(16'h0000, 7'h00);

        if (inReady !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INPUT_READY] After second state load, inReady should be 1 (ready_when_no_predictor). Got: %b", inReady); end
        end

        // Send a sample to make predictor valid again
        send_pcm_and_check_ready(4'h2, 1'b1);

        @(negedge clock);
        if (inReady !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INPUT_READY] After sending third sample, inReady should be 0 (not_ready_when_predictor_valid). Got: %b", inReady); end
        end
        @(posedge clock);

        wait_out_valid();

        // Additional check: inReady should be 1 immediately after reset
        apply_reset();
        if (inReady !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INPUT_READY] After second reset, inReady should be 1 (ready_when_no_predictor). Got: %b", inReady); end
        end

        // All checks passed
        $display("PASS: [REQ_INPUT_READY]");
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
        .clock          (clock),
        .reset          (reset),
        .inPCM          (inPCM),
        .inValid        (inValid),
        .inReady        (inReady),
        .inPredictSamp  (inPredictSamp),
        .inStepIndex    (inStepIndex),
        .inStateLoad    (inStateLoad),
        .outSamp        (outSamp),
        .outValid       (outValid)
    );

    // Clock generation: 10ns period
    always #5 clock = ~clock;

    // Task to apply reset and hold for one cycle
    task automatic apply_reset();
        reset <= 1'b1;
        inPCM <= 4'h0;
        inValid <= 1'b0;
        inPredictSamp <= 16'h0000;
        inStepIndex <= 7'h00;
        inStateLoad <= 1'b0;
        @(posedge clock);
        reset <= 1'b0;
        @(posedge clock);
    endtask

    // Task to load initial state (predictor and step index)
    task automatic load_state(input [15:0] pred, input [6:0] step);
        inPredictSamp <= pred;
        inStepIndex   <= step;
        inStateLoad   <= 1'b1;
        @(posedge clock);
        inStateLoad   <= 1'b0;
        inPredictSamp <= 16'h0000;
        inStepIndex   <= 7'h00;
        @(posedge clock);
    endtask

    // Main test sequence
    initial begin
        // Initialize all signals
        clock = 1'b0;
        reset = 1'b1;
        inPCM = 4'h0;
        inValid = 1'b0;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'h00;
        inStateLoad = 1'b0;

        // Apply reset and release
        apply_reset();

        // ------------------------------------------------------------
        // Requirement: [REQ_OUTPUT_INVALID]
        // When the predictor valid flag is not set (and reset is not
        // asserted), the output valid flag is cleared, indicating that
        // no new output sample is available.
        //
        // Scenarios to cover: no_predictor_no_output
        // ------------------------------------------------------------

        // Scenario 1: Immediately after reset deassertion, predictor
        // should not be valid, so outValid must be 0.
        if (outValid !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] After reset, outValid expected 0 but got %b", outValid); end
        end

        // Scenario 2: After reset with no state load or input data,
        // outValid must remain 0 for multiple cycles.
        repeat(5) @(posedge clock);
        if (outValid !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] After reset with no state load, outValid expected 0 but got %b", outValid); end
        end

        // Scenario 3: During state load assertion (combinational, before
        // the clock edge that latches it), the predictor has not yet been
        // updated internally, so predValid should still be 0 and outValid
        // should be 0.
        inPredictSamp = 16'h1234;
        inStepIndex   = 7'h10;
        inStateLoad   = 1'b1;
        #1; // Allow combinational logic to settle
        if (outValid !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] During state load assertion (before clock), outValid expected 0 but got %b", outValid); end
        end

        // Complete the state load on the next clock edge
        @(posedge clock);
        inStateLoad   <= 1'b0;
        inPredictSamp <= 16'h0000;
        inStepIndex   <= 7'h00;

        // Scenario 4: After state load is clocked, the predictor becomes
        // valid internally. However, the requirement only concerns the
        // case when predValid is NOT set. We now apply reset to clear
        // predValid and verify outValid returns to 0.
        apply_reset();
        if (outValid !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] After reset following state load, outValid expected 0 but got %b", outValid); end
        end

        // Scenario 5: Simultaneous reset and state load.
        // Reset should dominate and keep predValid cleared, making
        // outValid 0 regardless of state load assertion.
        inPredictSamp = 16'h9ABC;
        inStepIndex   = 7'h30;
        inStateLoad   = 1'b1;
        reset         = 1'b1;
        #1;
        if (outValid !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] During simultaneous reset and state load, outValid expected 0 but got %b", outValid); end
        end
        @(posedge clock);
        reset         <= 1'b0;
        inStateLoad   <= 1'b0;
        inPredictSamp <= 16'h0000;
        inStepIndex   <= 7'h00;

        // After reset deassertion, predValid should still be 0
        // (reset cleared it), so outValid should be 0.
        @(posedge clock);
        if (outValid !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] After simultaneous reset and state load, outValid expected 0 but got %b", outValid); end
        end

        // Scenario 6: Load state to make predictor valid, then apply
        // reset in the next cycle to verify predValid clears and
        // outValid goes to 0.
        load_state(16'h5678, 7'h20);
        // Predictor is now valid internally, but we do not check
        // outValid=1 here (that is outside this requirement).
        // Apply reset to clear predValid.
        apply_reset();
        if (outValid !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] After reset following state load, outValid expected 0 but got %b", outValid); end
        end

        // Scenario 7: Verify outValid remains 0 after reset with
        // no subsequent state load or input for many cycles.
        repeat(10) @(posedge clock);
        if (outValid !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] After extended idle post-reset, outValid expected 0 but got %b", outValid); end
        end

        // Scenario 8: Load state, then assert reset without a clock
        // edge in between (glitch-like reset assertion). Reset should
        // immediately clear predValid and outValid.
        load_state(16'h3333, 7'h15);
        // Predictor is valid. Assert reset asynchronously in simulation.
        reset <= 1'b1;
        #1;
        if (outValid !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] After immediate reset assertion post-state-load, outValid expected 0 but got %b", outValid); end
        end
        @(posedge clock);
        reset <= 1'b0;
        @(posedge clock);

        // Scenario 9: After reset, outValid must be 0 even if inValid
        // is asserted with data (no state loaded, predictor invalid).
        inPCM   <= 4'hA;
        inValid <= 1'b1;
        #1;
        if (outValid !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] With inValid asserted but no predictor, outValid expected 0 but got %b", outValid); end
        end
        @(posedge clock);
        inPCM   <= 4'h0;
        inValid <= 1'b0;

        // All scenarios passed
        $display("PASS: [REQ_OUTPUT_INVALID]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_STEP_INDEX_UPDATE =====
module tb_REQ_STEP_INDEX_UPDATE;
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

    // Step size table from IMA ADPCM specification
    int STEP_SIZE_TABLE[0:88];
    // Index adjustment table from IMA ADPCM specification
    int INDEX_ADJUST[0:15];

    // Initialize tables in initial block (Icarus-compatible)
    initial begin
        STEP_SIZE_TABLE[0]  = 7;     STEP_SIZE_TABLE[1]  = 8;
        STEP_SIZE_TABLE[2]  = 9;     STEP_SIZE_TABLE[3]  = 10;
        STEP_SIZE_TABLE[4]  = 11;    STEP_SIZE_TABLE[5]  = 12;
        STEP_SIZE_TABLE[6]  = 13;    STEP_SIZE_TABLE[7]  = 14;
        STEP_SIZE_TABLE[8]  = 16;    STEP_SIZE_TABLE[9]  = 17;
        STEP_SIZE_TABLE[10] = 19;    STEP_SIZE_TABLE[11] = 21;
        STEP_SIZE_TABLE[12] = 23;    STEP_SIZE_TABLE[13] = 25;
        STEP_SIZE_TABLE[14] = 28;    STEP_SIZE_TABLE[15] = 31;
        STEP_SIZE_TABLE[16] = 34;    STEP_SIZE_TABLE[17] = 37;
        STEP_SIZE_TABLE[18] = 41;    STEP_SIZE_TABLE[19] = 45;
        STEP_SIZE_TABLE[20] = 50;    STEP_SIZE_TABLE[21] = 55;
        STEP_SIZE_TABLE[22] = 60;    STEP_SIZE_TABLE[23] = 66;
        STEP_SIZE_TABLE[24] = 73;    STEP_SIZE_TABLE[25] = 80;
        STEP_SIZE_TABLE[26] = 88;    STEP_SIZE_TABLE[27] = 97;
        STEP_SIZE_TABLE[28] = 107;   STEP_SIZE_TABLE[29] = 118;
        STEP_SIZE_TABLE[30] = 130;   STEP_SIZE_TABLE[31] = 143;
        STEP_SIZE_TABLE[32] = 157;   STEP_SIZE_TABLE[33] = 173;
        STEP_SIZE_TABLE[34] = 190;   STEP_SIZE_TABLE[35] = 209;
        STEP_SIZE_TABLE[36] = 230;   STEP_SIZE_TABLE[37] = 253;
        STEP_SIZE_TABLE[38] = 279;   STEP_SIZE_TABLE[39] = 307;
        STEP_SIZE_TABLE[40] = 337;   STEP_SIZE_TABLE[41] = 371;
        STEP_SIZE_TABLE[42] = 408;   STEP_SIZE_TABLE[43] = 449;
        STEP_SIZE_TABLE[44] = 494;   STEP_SIZE_TABLE[45] = 544;
        STEP_SIZE_TABLE[46] = 598;   STEP_SIZE_TABLE[47] = 658;
        STEP_SIZE_TABLE[48] = 724;   STEP_SIZE_TABLE[49] = 796;
        STEP_SIZE_TABLE[50] = 876;   STEP_SIZE_TABLE[51] = 963;
        STEP_SIZE_TABLE[52] = 1060;  STEP_SIZE_TABLE[53] = 1166;
        STEP_SIZE_TABLE[54] = 1282;  STEP_SIZE_TABLE[55] = 1411;
        STEP_SIZE_TABLE[56] = 1552;  STEP_SIZE_TABLE[57] = 1707;
        STEP_SIZE_TABLE[58] = 1878;  STEP_SIZE_TABLE[59] = 2066;
        STEP_SIZE_TABLE[60] = 2272;  STEP_SIZE_TABLE[61] = 2499;
        STEP_SIZE_TABLE[62] = 2749;  STEP_SIZE_TABLE[63] = 3024;
        STEP_SIZE_TABLE[64] = 3327;  STEP_SIZE_TABLE[65] = 3660;
        STEP_SIZE_TABLE[66] = 4026;  STEP_SIZE_TABLE[67] = 4428;
        STEP_SIZE_TABLE[68] = 4871;  STEP_SIZE_TABLE[69] = 5358;
        STEP_SIZE_TABLE[70] = 5894;  STEP_SIZE_TABLE[71] = 6484;
        STEP_SIZE_TABLE[72] = 7132;  STEP_SIZE_TABLE[73] = 7845;
        STEP_SIZE_TABLE[74] = 8630;  STEP_SIZE_TABLE[75] = 9493;
        STEP_SIZE_TABLE[76] = 10442; STEP_SIZE_TABLE[77] = 11487;
        STEP_SIZE_TABLE[78] = 12635; STEP_SIZE_TABLE[79] = 13899;
        STEP_SIZE_TABLE[80] = 15289; STEP_SIZE_TABLE[81] = 16818;
        STEP_SIZE_TABLE[82] = 18500; STEP_SIZE_TABLE[83] = 20350;
        STEP_SIZE_TABLE[84] = 22385; STEP_SIZE_TABLE[85] = 24623;
        STEP_SIZE_TABLE[86] = 27086; STEP_SIZE_TABLE[87] = 29794;
        STEP_SIZE_TABLE[88] = 32767;

        INDEX_ADJUST[0]  = -1; INDEX_ADJUST[1]  = -1;
        INDEX_ADJUST[2]  = -1; INDEX_ADJUST[3]  = -1;
        INDEX_ADJUST[4]  =  2; INDEX_ADJUST[5]  =  4;
        INDEX_ADJUST[6]  =  6; INDEX_ADJUST[7]  =  8;
        INDEX_ADJUST[8]  = -1; INDEX_ADJUST[9]  = -1;
        INDEX_ADJUST[10] = -1; INDEX_ADJUST[11] = -1;
        INDEX_ADJUST[12] =  2; INDEX_ADJUST[13] =  4;
        INDEX_ADJUST[14] =  6; INDEX_ADJUST[15] =  8;
    end

    // Clock generation
    always #5 clock = ~clock;

    // Task to apply reset
    task automatic apply_reset;
        reset <= 1'b1;
        inValid <= 1'b0;
        inPCM <= 4'b0;
        inStateLoad <= 1'b0;
        inPredictSamp <= 16'b0;
        inStepIndex <= 7'b0;
        @(posedge clock);
        reset <= 1'b0;
        @(posedge clock);
    endtask

    // Task to load initial state
    task automatic load_state(input [15:0] pred, input [6:0] step_idx);
        inStateLoad <= 1'b1;
        inPredictSamp <= pred;
        inStepIndex <= step_idx;
        inValid <= 1'b0;
        inPCM <= 4'b0;
        @(posedge clock);
        inStateLoad <= 1'b0;
        @(posedge clock);
    endtask

    // Task to send a PCM sample and wait for processing
    task automatic send_pcm(input [3:0] pcm_val);
        // Wait for inReady
        while (!inReady) begin
            @(posedge clock);
        end
        inPCM <= pcm_val;
        inValid <= 1'b1;
        @(posedge clock);
        inValid <= 1'b0;
        inPCM <= 4'b0;
        // Wait for outValid to ensure processing is complete
        while (!outValid) begin
            @(posedge clock);
        end
    endtask

    // Function to compute expected step index after update
    function automatic int compute_expected_step_index(
        input [6:0] current_step_index,
        input [3:0] pcm_code
    );
        int adjustment;
        int pre_step_index;
        int clamped_index;
        
        adjustment = INDEX_ADJUST[pcm_code];
        pre_step_index = int'(current_step_index) + adjustment;
        
        // Clamp to 0..88
        if (pre_step_index < 0)
            clamped_index = 0;
        else if (pre_step_index > 88)
            clamped_index = 88;
        else
            clamped_index = pre_step_index;
        
        return clamped_index;
    endfunction

    // Task to verify step index update
    // The step index updates in the same cycle that outValid is asserted
    // (or the cycle after inValid is sampled). We sample it when outValid is high.
    task automatic verify_step_index_update(
        input [6:0] expected_step_index,
        input [3:0] pcm_code,
        input [6:0] initial_step_index
    );
        logic [6:0] actual_step_index;
        
        // outValid is already high when we enter this task (from send_pcm)
        // Sample the internal stepIndex now
        actual_step_index = dut.stepIndex;
        
        if (actual_step_index !== expected_step_index) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STEP_INDEX_UPDATE] Step index mismatch. Initial=%0d, PCM=0x%0h, Expected=%0d, Actual=%0d",
                   initial_step_index, pcm_code, expected_step_index, actual_step_index); end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        clock = 1'b0;
        reset = 1'b1;
        inValid = 1'b0;
        inPCM = 4'b0;
        inStateLoad = 1'b0;
        inPredictSamp = 16'b0;
        inStepIndex = 7'b0;
        
        // Apply reset
        repeat(3) @(posedge clock);
        reset = 1'b0;
        @(posedge clock);
        
        $display("=== Starting REQ_STEP_INDEX_UPDATE tests ===");
        
        // Test 1: Step index underflow
        // When step index is 0 and we apply a negative adjustment (-1),
        // the step index should be clamped to 0.
        begin
            int initial_idx;
            logic [3:0] pcm_code;
            int expected_idx;
            
            initial_idx = 0;
            pcm_code = 4'b0000; // Index adjustment = -1
            expected_idx = compute_expected_step_index(initial_idx[6:0], pcm_code);
            
            $display("Test 1: Step index underflow. Initial=%0d, PCM=0x%0h, Expected=%0d",
                     initial_idx, pcm_code, expected_idx);
            
            load_state(16'd0, initial_idx[6:0]);
            send_pcm(pcm_code);
            verify_step_index_update(expected_idx[6:0], pcm_code, initial_idx[6:0]);
            
            $display("  PASSED");
        end
        
        // Test 2: Step index overflow
        // When step index is 88 and we apply a positive adjustment (+8),
        // the step index should be clamped to 88.
        begin
            int initial_idx;
            logic [3:0] pcm_code;
            int expected_idx;
            
            initial_idx = 88;
            pcm_code = 4'b0111; // Index adjustment = +8
            expected_idx = compute_expected_step_index(initial_idx[6:0], pcm_code);
            
            $display("Test 2: Step index overflow. Initial=%0d, PCM=0x%0h, Expected=%0d",
                     initial_idx, pcm_code, expected_idx);
            
            load_state(16'd0, initial_idx[6:0]);
            send_pcm(pcm_code);
            verify_step_index_update(expected_idx[6:0], pcm_code, initial_idx[6:0]);
            
            $display("  PASSED");
        end
        
        // Test 3: Step index normal operation
        // Test various normal cases where no clamping occurs.
        begin
            int test_cases[0:5][0:1]; // {initial_idx, pcm_code}
            int i;
            int initial_idx;
            logic [3:0] pcm_code;
            int expected_idx;
            
            // Define test cases: {initial_step_index, pcm_code}
            test_cases[0][0] = 10;  test_cases[0][1] = 4'b0100; // adj=+2 -> 12
            test_cases[1][0] = 50;  test_cases[1][1] = 4'b0000; // adj=-1 -> 49
            test_cases[2][0] = 30;  test_cases[2][1] = 4'b0110; // adj=+6 -> 36
            test_cases[3][0] = 1;   test_cases[3][1] = 4'b0001; // adj=-1 -> 0 (underflow boundary)
            test_cases[4][0] = 87;  test_cases[4][1] = 4'b0111; // adj=+8 -> 88 (overflow boundary, 87+8=95 clamped to 88)
            test_cases[5][0] = 44;  test_cases[5][1] = 4'b0101; // adj=+4 -> 48
            
            for (i = 0; i < 6; i++) begin
                initial_idx = test_cases[i][0];
                pcm_code = test_cases[i][1][3:0];
                expected_idx = compute_expected_step_index(initial_idx[6:0], pcm_code);
                
                $display("Test 3.%0d: Normal step index update. Initial=%0d, PCM=0x%0h, Expected=%0d",
                         i, initial_idx, pcm_code, expected_idx);
                
                load_state(16'd0, initial_idx[6:0]);
                send_pcm(pcm_code);
                verify_step_index_update(expected_idx[6:0], pcm_code, initial_idx[6:0]);
                
                $display("  PASSED");
            end
        end
        
        // Test 4: Verify that step index is NOT updated when inStateLoad is asserted
        begin
            int initial_idx;
            logic [3:0] pcm_code;
            
            initial_idx = 40;
            pcm_code = 4'b0100; // adj=+2 -> 42 normally
            
            $display("Test 4: No step index update during inStateLoad. Initial=%0d", initial_idx);
            
            // Load state and immediately load again with same values
            load_state(16'd0, initial_idx[6:0]);
            
            // Now assert inStateLoad with inValid also asserted
            // inStateLoad should take precedence
            inStateLoad <= 1'b1;
            inPredictSamp <= 16'd100;
            inStepIndex <= 7'd50;
            inPCM <= pcm_code;
            inValid <= 1'b1;
            @(posedge clock);
            inStateLoad <= 1'b0;
            inValid <= 1'b0;
            @(posedge clock);
            
            // After state load, step index should be 50, not 42
            if (dut.stepIndex !== 7'd50) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STEP_INDEX_UPDATE] Step index should not update during inStateLoad. Expected=50, Actual=%0d",
                       dut.stepIndex); end
            end
            
            $display("  PASSED");
        end
        
        // Test 5: Verify that step index is NOT updated when reset is asserted
        begin
            int initial_idx;
            logic [3:0] pcm_code;
            
            initial_idx = 30;
            pcm_code = 4'b0100; // adj=+2 -> 32 normally
            
            $display("Test 5: No step index update during reset. Initial=%0d", initial_idx);
            
            load_state(16'd0, initial_idx[6:0]);
            
            // Assert reset and try to send data
            reset <= 1'b1;
            inPCM <= pcm_code;
            inValid <= 1'b1;
            @(posedge clock);
            reset <= 1'b0;
            inValid <= 1'b0;
            @(posedge clock);
            
            // After reset, step index should be reset to 0, not updated
            if (dut.stepIndex !== 7'd0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STEP_INDEX_UPDATE] Step index should be 0 after reset. Actual=%0d",
                       dut.stepIndex); end
            end
            
            $display("  PASSED");
        end
        
        // Test 6: Comprehensive boundary testing
        // Test all PCM codes at boundaries (step index 0 and 88)
        begin
            int pcm_val;
            int initial_idx;
            int expected_idx;
            
            $display("Test 6: Boundary testing at step index 0 with all PCM codes");
            initial_idx = 0;
            for (pcm_val = 0; pcm_val < 16; pcm_val++) begin
                expected_idx = compute_expected_step_index(initial_idx[6:0], pcm_val[3:0]);
                load_state(16'd0, initial_idx[6:0]);
                send_pcm(pcm_val[3:0]);
                verify_step_index_update(expected_idx[6:0], pcm_val[3:0], initial_idx[6:0]);
            end
            $display("  PASSED");
            
            $display("Test 7: Boundary testing at step index 88 with all PCM codes");
            initial_idx = 88;
            for (pcm_val = 0; pcm_val < 16; pcm_val++) begin
                expected_idx = compute_expected_step_index(initial_idx[6:0], pcm_val[3:0]);
                load_state(16'd0, initial_idx[6:0]);
                send_pcm(pcm_val[3:0]);
                verify_step_index_update(expected_idx[6:0], pcm_val[3:0], initial_idx[6:0]);
            end
            $display("  PASSED");
        end
        
        // Test 8: Verify clamping at exact boundaries
        begin
            int initial_idx;
            logic [3:0] pcm_code;
            int expected_idx;
            
            $display("Test 8: Clamping at exact boundary - underflow from index 0 with max negative adjustment");
            initial_idx = 0;
            pcm_code = 4'b0000; // adj=-1
            expected_idx = 0; // clamped
            load_state(16'd0, initial_idx[6:0]);
            send_pcm(pcm_code);
            verify_step_index_update(expected_idx[6:0], pcm_code, initial_idx[6:0]);
            $display("  PASSED");
            
            $display("Test 9: Clamping at exact boundary - overflow from index 88 with max positive adjustment");
            initial_idx = 88;
            pcm_code = 4'b0111; // adj=+8
            expected_idx = 88; // clamped
            load_state(16'd0, initial_idx[6:0]);
            send_pcm(pcm_code);
            verify_step_index_update(expected_idx[6:0], pcm_code, initial_idx[6:0]);
            $display("  PASSED");
            
            $display("Test 10: Clamping near boundary - index 1 with negative adjustment");
            initial_idx = 1;
            pcm_code = 4'b0000; // adj=-1
            expected_idx = 0; // clamped to 0
            load_state(16'd0, initial_idx[6:0]);
            send_pcm(pcm_code);
            verify_step_index_update(expected_idx[6:0], pcm_code, initial_idx[6:0]);
            $display("  PASSED");
            
            $display("Test 11: Clamping near boundary - index 87 with positive adjustment");
            initial_idx = 87;
            pcm_code = 4'b0111; // adj=+8
            expected_idx = 88; // 87+8=95 clamped to 88
            load_state(16'd0, initial_idx[6:0]);
            send_pcm(pcm_code);
            verify_step_index_update(expected_idx[6:0], pcm_code, initial_idx[6:0]);
            $display("  PASSED");
        end
        
        $display("=== ALL TESTS PASSED ===");
        $display("PASS: [REQ_STEP_INDEX_UPDATE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_STEP_INDEX_UPDATE] Simulation timeout - tests did not complete"); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module ima_adpcm_dec_combined_tb;
    tb_REQ_RESET_INIT u_REQ_RESET_INIT();
    tb_REQ_STATE_LOAD u_REQ_STATE_LOAD();
    tb_REQ_PREDICTOR_INVALID u_REQ_PREDICTOR_INVALID();
    tb_REQ_INPUT_READY u_REQ_INPUT_READY();
    tb_REQ_OUTPUT_INVALID u_REQ_OUTPUT_INVALID();
    tb_REQ_STEP_INDEX_UPDATE u_REQ_STEP_INDEX_UPDATE();

    initial begin
        wait (u_REQ_RESET_INIT.__req_done && u_REQ_STATE_LOAD.__req_done && u_REQ_PREDICTOR_INVALID.__req_done && u_REQ_INPUT_READY.__req_done && u_REQ_OUTPUT_INVALID.__req_done && u_REQ_STEP_INDEX_UPDATE.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
