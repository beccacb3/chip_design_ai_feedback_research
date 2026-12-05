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

    // Task to check DUT outputs after reset
    task check_reset_state;
        begin
            // Check initial state after reset
            if (outSamp !== 16'h0000) 
                $fatal(1, "FAIL: [REQ_RESET_INIT] Output sample not zero after reset");
            if (outValid !== 1'b0) 
                $fatal(1, "FAIL: [REQ_RESET_INIT] Output valid not deasserted after reset");
            if (inReady !== 1'b0) 
                $fatal(1, "FAIL: [REQ_RESET_INIT] Input ready not deasserted after reset");
        end
    endtask

    // Test procedure
    initial begin
        // Initialize signals
        reset = 1'b0;
        inPCM = 4'b0000;
        inValid = 1'b0;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'b0000000;
        inStateLoad = 1'b0;

        // Apply reset
        reset = 1'b1;
        #(CLK_PERIOD); // Wait for one clock cycle
        reset = 1'b0;

        // Wait for additional clock cycles to allow DUT to stabilize
        #(2 * CLK_PERIOD); // Wait for two clock cycles

        // Check the state after reset
        check_reset_state();

        // If all checks pass
        $display("PASS: [REQ_RESET_INIT]");
        $finish;
    end

endmodule
