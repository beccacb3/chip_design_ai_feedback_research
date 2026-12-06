module tb_REQ_INPUT_READY;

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

    // Task to send a valid PCM sample
    task automatic send_pcm(input [3:0] pcm);
        inPCM <= pcm;
        inValid <= 1'b1;
        @(posedge clock);
        inValid <= 1'b0;
        inPCM <= 4'h0;
    endtask

    // Task to wait for outValid and capture output
    task automatic wait_output(output logic [15:0] samp);
        // Wait until outValid is asserted
        while (!outValid) begin
            @(posedge clock);
        end
        samp = outSamp;
        @(posedge clock); // consume the valid cycle
    endtask

    // Initial block for test sequence
    initial begin
        // Initialize clock
        clock = 1'b0;

        // Apply reset
        apply_reset();

        // ------------------------------------------------------------
        // Test 1: ready_when_no_predictor
        // After reset, no valid predictor should be present.
        // inReady should be asserted.
        // ------------------------------------------------------------
        if (inReady !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] After reset, inReady expected 1 but got %b", inReady);
        end

        // Load initial state to establish a predictor
        load_state(16'h1000, 7'h20);

        // After state load, the predictor becomes valid (predValid internal).
        // According to spec, inReady should be deasserted when holding a valid predictor.
        // Wait one cycle for state load to take effect.
        @(posedge clock);
        if (inReady !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] After state load, inReady expected 0 but got %b", inReady);
        end

        // Now send a PCM sample to consume the predictor and produce output
        send_pcm(4'h5);
        // After sending, the module processes and eventually outputs a sample.
        // Once outValid is asserted, the predictor should be consumed and inReady
        // should become asserted again (ready for next input).
        // Wait for output
        begin
            logic [15:0] dummy;
            wait_output(dummy);
        end

        // After output is produced, the internal predValid should be cleared,
        // so inReady should be high again.
        @(posedge clock);
        if (inReady !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] After output consumed, inReady expected 1 but got %b", inReady);
        end

        // ------------------------------------------------------------
        // Test 2: not_ready_when_predictor_valid
        // Load state again to make predictor valid.
        // ------------------------------------------------------------
        load_state(16'h2000, 7'h10);
        @(posedge clock);
        if (inReady !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] After second state load, inReady expected 0 but got %b", inReady);
        end

        // Send another PCM sample, but this time check inReady remains low
        // until output is produced.
        send_pcm(4'hA);
        // Immediately after sending, inReady should still be low because
        // the module is processing and predValid is still set (or being set).
        // Actually, the spec says inReady indicates when decoder is not holding
        // a valid predictor. After sending inValid, the module may accept the
        // data and start processing. The predictor may become invalid only after
        // output is generated. So inReady should remain low until outValid.
        @(posedge clock);
        if (inReady !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] During processing, inReady expected 0 but got %b", inReady);
        end

        // Wait for output
        begin
            logic [15:0] dummy;
            wait_output(dummy);
        end

        // After output, inReady should be high again
        @(posedge clock);
        if (inReady !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] After second output, inReady expected 1 but got %b", inReady);
        end

        // ------------------------------------------------------------
        // Additional corner: reset during valid predictor
        // ------------------------------------------------------------
        load_state(16'h3000, 7'h30);
        @(posedge clock);
        // Apply reset
        reset <= 1'b1;
        @(posedge clock);
        reset <= 1'b0;
        @(posedge clock);
        // After reset, predictor should be invalid, inReady high
        if (inReady !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] After reset during valid predictor, inReady expected 1 but got %b", inReady);
        end

        // ------------------------------------------------------------
        // All checks passed
        // ------------------------------------------------------------
        $display("PASS: [REQ_INPUT_READY]");
        $finish;
    end

endmodule
