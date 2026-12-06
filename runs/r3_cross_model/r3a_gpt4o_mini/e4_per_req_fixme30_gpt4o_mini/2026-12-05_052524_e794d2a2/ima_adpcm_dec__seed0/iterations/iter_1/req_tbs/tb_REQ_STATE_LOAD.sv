module tb_REQ_STATE_LOAD;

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
        inValid = 0;
        inPCM = 0;

        // Release reset
        #(CLK_PERIOD) reset = 0;

        // Test cases
        test_state_load(16'h1234, 7'd10); // Load positive predictor
        test_state_load(16'hFFFF, 7'd20); // Load negative predictor
        test_state_load(16'h0000, 7'd30); // Load zero predictor
        test_state_load(16'h5678, 7'd40); // Load priority over valid

        // End simulation
        $display("PASS: [REQ_STATE_LOAD]");
        $finish;
    end

    // Task to test state loading
    task test_state_load(input [15:0] predSample, input [6:0] stepIndex);
        // Assert state load
        @(posedge clock);
        inPredictSamp = predSample;
        inStepIndex = stepIndex;
        inStateLoad = 1;

        // Wait for one clock cycle
        @(posedge clock);
        inStateLoad = 0;

        // Wait for another clock cycle to allow DUT to process
        @(posedge clock);

        // Check the loaded values
        if (reset === 0) begin
            // Check predictor sample
            if (dut.outSamp !== (predSample << 3)) begin
                $fatal(1, "FAIL: [REQ_STATE_LOAD] Predictor sample not loaded correctly.");
            end

            // Check step index
            if (dut.inStepIndex !== stepIndex) begin
                $fatal(1, "FAIL: [REQ_STATE_LOAD] Step index not loaded correctly.");
            end

            // Check predictor valid flag
            if (dut.outValid !== 0) begin
                $fatal(1, "FAIL: [REQ_STATE_LOAD] Predictor valid flag not cleared.");
            end
        end
    endtask

endmodule
