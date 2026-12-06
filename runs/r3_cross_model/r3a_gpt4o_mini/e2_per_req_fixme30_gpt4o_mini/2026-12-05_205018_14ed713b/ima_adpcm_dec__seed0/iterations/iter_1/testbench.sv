`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET_INIT =====
module tb_REQ_RESET_INIT;
    reg __req_done = 1'b0;

    // Parameters
    localparam CLK_PERIOD = 10; // Clock period in time units

    // DUT Signals
    reg clock;
    reg reset;
    reg [3:0] inPCM;
    reg inValid;
    reg [15:0] inPredictSamp;
    reg [6:0] inStepIndex;
    reg inStateLoad;
    wire inReady;
    wire [15:0] outSamp;
    wire outValid;

    // Instantiate the DUT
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
        forever #(CLK_PERIOD / 2) clock = ~clock;
    end

    // Task to check DUT outputs
    task check_outputs;
        input [15:0] expected_outSamp;
        input expected_outValid;
        begin
            // Wait for output to be valid
            @(posedge clock);
            if (outValid !== expected_outValid) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] Output valid mismatch"); end
            end
            if (outSamp !== expected_outSamp) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] Output sample mismatch"); end
            end
        end
    endtask

    // Test procedure
    initial begin
        // Initialize signals
        reset = 0;
        inPCM = 4'b0000;
        inValid = 0;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'b0000000;
        inStateLoad = 0;

        // Assert reset
        reset = 1;
        @(posedge clock);
        reset = 0;

        // Check internal state after reset
        check_outputs(16'h0000, 1'b0); // outSamp should be 0, outValid should be 0

        // Additional checks for internal state
        if (inReady !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] inReady should be asserted after reset"); end
        end

        // End of test
        $display("PASS: [REQ_RESET_INIT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_STATE_LOAD =====
module tb_REQ_STATE_LOAD;
    reg __req_done = 1'b0;

    // Parameters
    localparam CLK_PERIOD = 10; // Clock period in time units

    // DUT Signals
    reg         reset;
    reg         clock;
    reg [3:0]   inPCM;
    reg         inValid;
    reg [15:0]  inPredictSamp;
    reg [6:0]   inStepIndex;
    reg         inStateLoad;
    wire        inReady;
    wire [15:0] outSamp;
    wire        outValid;

    // Instantiate the DUT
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
        forever #(CLK_PERIOD / 2) clock = ~clock;
    end

    // Test procedure
    initial begin
        // Initialize signals
        reset = 1;
        inStateLoad = 0;
        inPredictSamp = 0;
        inStepIndex = 0;
        inPCM = 0;
        inValid = 0;

        // Release reset
        #(CLK_PERIOD);
        reset = 0;

        // Test cases
        test_state_load(16'h1234, 7'd10); // Load positive predictor
        test_state_load(16'hFFFF, 7'd20); // Load negative predictor
        test_state_load(16'h0000, 7'd30); // Load zero predictor
        test_state_load(16'h5678, 7'd40); // Load priority over valid

        // End simulation
        $display("PASS: [REQ_STATE_LOAD]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to perform state load tests
    task test_state_load(input [15:0] predSample, input [6:0] stepIndex);
        begin
            // Set inputs
            inPredictSamp = predSample;
            inStepIndex = stepIndex;
            inStateLoad = 1; // Assert state load
            #(CLK_PERIOD); // Wait for one clock cycle

            // Check outputs
            if (reset == 0) begin
                // Check predictor sample loaded correctly
                if (dut.predictorSamp !== (predSample << 3)) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATE_LOAD] Predictor sample not loaded correctly."); end
                end

                // Check step index loaded correctly
                if (dut.stepIndex !== stepIndex) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATE_LOAD] Step index not loaded correctly."); end
                end

                // Check predictor valid flag is cleared
                if (dut.predValid !== 0) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATE_LOAD] Predictor valid flag not cleared."); end
                end
            end

            // Deassert state load for next test
            inStateLoad = 0;
            #(CLK_PERIOD); // Wait for one clock cycle
        end
    endtask

endmodule

// ===== Requirement Group: REQ_OUTPUT_INVALID =====
module tb_REQ_OUTPUT_INVALID;
    reg __req_done = 1'b0;

    // Parameters
    localparam CLK_PERIOD = 10; // Clock period in time units

    // DUT Signals
    reg         reset;
    reg         clock;
    reg [3:0]   inPCM;
    reg         inValid;
    reg [15:0]  inPredictSamp;
    reg [6:0]   inStepIndex;
    reg         inStateLoad;
    wire        inReady;
    wire [15:0] outSamp;
    wire        outValid;

    // Instantiate the DUT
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
        forever #(CLK_PERIOD / 2) clock = ~clock;
    end

    // Test procedure
    initial begin
        // Initialize signals
        reset = 1;
        inPCM = 4'b0000;
        inValid = 0;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'b0000000;
        inStateLoad = 0;

        // Release reset
        #(CLK_PERIOD) reset = 0;

        // Test case: No predictor valid, check output valid
        // Scenario: No predictor, no output
        inValid = 1; // Set inValid to indicate input is valid
        inPCM = 4'b0001; // Example input, can be any valid ADPCM code
        inStateLoad = 1; // Load initial state
        inPredictSamp = 16'h1234; // Example initial predictor
        inStepIndex = 7'b0000001; // Example initial step index

        // Wait for a clock cycle
        #(CLK_PERIOD);
        inStateLoad = 0; // Clear state load signal

        // Wait for another clock cycle to allow processing
        #(CLK_PERIOD);

        // Check output valid flag
        if (outValid) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] Output valid should be cleared when predictor is not valid."); end
        end

        // Reset the DUT
        reset = 1;
        #(CLK_PERIOD) reset = 0;

        // End of test
        $display("PASS: [REQ_OUTPUT_INVALID]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module ima_adpcm_dec_combined_tb;
    tb_REQ_RESET_INIT u_REQ_RESET_INIT();
    tb_REQ_STATE_LOAD u_REQ_STATE_LOAD();
    tb_REQ_OUTPUT_INVALID u_REQ_OUTPUT_INVALID();

    initial begin
        wait (u_REQ_RESET_INIT.__req_done && u_REQ_STATE_LOAD.__req_done && u_REQ_OUTPUT_INVALID.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
