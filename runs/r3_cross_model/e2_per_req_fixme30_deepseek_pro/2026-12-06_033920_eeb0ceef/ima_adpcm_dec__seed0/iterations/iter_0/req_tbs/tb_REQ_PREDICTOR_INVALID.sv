module tb_REQ_PREDICTOR_INVALID;

    // DUT signals
    logic            clock;
    logic            reset;
    logic [3:0]      inPCM;
    logic            inValid;
    logic            inReady;
    logic [15:0]     inPredictSamp;
    logic [6:0]      inStepIndex;
    logic            inStateLoad;
    logic [15:0]     outSamp;
    logic            outValid;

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

    // Task to apply reset
    task automatic apply_reset();
        @(negedge clock);
        reset <= 1'b1;
        inValid <= 1'b0;
        inPCM <= 4'h0;
        inPredictSamp <= 16'h0000;
        inStepIndex <= 7'h00;
        inStateLoad <= 1'b0;
        @(negedge clock);
        reset <= 1'b0;
        @(negedge clock); // Allow one cycle for reset deassertion to settle
    endtask

    // Task to load initial state via inStateLoad
    task automatic load_state(input [15:0] pred, input [6:0] step);
        @(negedge clock);
        inPredictSamp <= pred;
        inStepIndex   <= step;
        inStateLoad   <= 1'b1;
        inValid       <= 1'b0;
        inPCM         <= 4'h0;
        @(negedge clock);
        inStateLoad   <= 1'b0;
        @(negedge clock); // Allow state load to take effect
    endtask

    // Task to provide a valid input sample
    task automatic send_valid_input(input [3:0] pcm);
        @(negedge clock);
        inPCM   <= pcm;
        inValid <= 1'b1;
        inStateLoad <= 1'b0;
        @(negedge clock);
        inValid <= 1'b0;
        inPCM   <= 4'h0;
    endtask

    // Task to wait for a specified number of clock cycles
    task automatic wait_cycles(input int n);
        repeat (n) @(negedge clock);
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        clock   = 1'b0;
        reset   = 1'b0;
        inPCM   = 4'h0;
        inValid = 1'b0;
        inPredictSamp = 16'h0000;
        inStepIndex   = 7'h00;
        inStateLoad   = 1'b0;

        // Apply reset
        apply_reset();

        // ------------------------------------------------------------
        // Test Scenario: no_valid_input
        // Description: When no valid input is present and neither reset
        // nor inStateLoad is asserted, the predictor valid flag is
        // cleared, indicating that no new predictor sample is available
        // for output generation.
        // ------------------------------------------------------------

        // Step 1: Load a known initial state to ensure the predictor
        // is valid after state load.
        load_state(16'h1234, 7'h10);

        // After state load, the predictor should be valid.
        // We can verify this by sending a valid input and checking
        // that outValid asserts. But for this test, we need to
        // observe the internal predValid flag indirectly.
        // The specification states that predValid indicates when
        // predictorSamp has been updated and is valid for generating
        // an output sample. When no valid input is present and
        // neither reset nor inStateLoad is asserted, predValid
        // should be cleared.

        // Step 2: Provide a valid input to ensure the predictor
        // becomes valid and produces an output.
        send_valid_input(4'h5);
        // After this, outValid should be high for at least one cycle.
        // We'll check that outValid is asserted.
        @(negedge clock);
        if (outValid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] Expected outValid after valid input, but got %b", outValid);
        end

        // Step 3: Now, with no valid input, no reset, and no inStateLoad,
        // the predictor valid flag should be cleared.
        // We need to observe that outValid is not asserted in subsequent
        // cycles when no new valid input is provided.
        // Wait a few cycles and check that outValid remains low.
        wait_cycles(3);
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] Expected outValid to be low when no valid input is present, but got %b", outValid);
        end

        // Step 4: Provide another valid input to confirm the module
        // can still process data after idle cycles.
        send_valid_input(4'hA);
        @(negedge clock);
        if (outValid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] Expected outValid after second valid input, but got %b", outValid);
        end

        // Step 5: Again, wait with no valid input and verify outValid
        // is deasserted.
        wait_cycles(2);
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] Expected outValid to be low after idle cycles, but got %b", outValid);
        end

        // Step 6: Ensure that reset also clears the predictor valid flag.
        // Apply reset and check that outValid is low.
        apply_reset();
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] Expected outValid to be low after reset, but got %b", outValid);
        end

        // Step 7: After reset, load state and verify outValid is not
        // asserted until a valid input is provided.
        load_state(16'h5678, 7'h20);
        // outValid should not be asserted just from state load
        // (spec says predValid is set by state load, but outValid
        // may require a valid input to propagate? Actually, the spec
        // says predValid indicates when predictorSamp has been updated
        // and is valid for generating an output sample. State load
        // updates predictorSamp, so predValid should be set.
        // However, outValid is generated from predValid and other
        // conditions. We'll check that outValid is not asserted
        // immediately after state load without a valid input.
        // Wait one cycle after state load.
        @(negedge clock);
        // The specification does not explicitly state that outValid
        // asserts after state load without a valid input. It says
        // outValid indicates when outSamp is valid. The output
        // generation logic may require a valid input to produce
        // outSamp. We'll verify that outValid is low.
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] Expected outValid to be low after state load without valid input, but got %b", outValid);
        end

        // Step 8: Provide a valid input and check outValid asserts.
        send_valid_input(4'h3);
        @(negedge clock);
        if (outValid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] Expected outValid after valid input following state load, but got %b", outValid);
        end

        // All checks passed
        $display("PASS: [REQ_PREDICTOR_INVALID]");
        $finish;
    end

endmodule
