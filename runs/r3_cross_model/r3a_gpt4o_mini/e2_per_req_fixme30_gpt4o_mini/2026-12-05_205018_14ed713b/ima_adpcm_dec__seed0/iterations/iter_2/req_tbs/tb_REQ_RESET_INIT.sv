module tb_REQ_RESET_INIT;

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
                $fatal(1, "FAIL: [REQ_RESET_INIT] Output valid mismatch");
            end
            if (outSamp !== expected_outSamp) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] Output sample mismatch");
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
            $fatal(1, "FAIL: [REQ_RESET_INIT] inReady should be asserted after reset");
        end

        // End of test
        $display("PASS: [REQ_RESET_INIT]");
        $finish;
    end

endmodule
