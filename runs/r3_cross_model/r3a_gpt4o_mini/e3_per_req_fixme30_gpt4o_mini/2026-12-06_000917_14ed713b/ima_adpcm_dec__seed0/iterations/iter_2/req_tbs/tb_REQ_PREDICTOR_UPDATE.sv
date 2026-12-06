module tb_REQ_PREDICTOR_UPDATE;

    // Parameters
    localparam MAX_POSITIVE_VALUE = 16'h7FFF; // Maximum positive value for 16-bit signed
    localparam MAX_NEGATIVE_VALUE = 16'h8000; // Maximum negative value for 16-bit signed

    // DUT signals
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
        forever #5 clock = ~clock; // 10 time units clock period
    end

    // Test procedure
    initial begin
        // Initialize signals
        reset = 1;
        inValid = 0;
        inStateLoad = 0;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'h00;
        inPCM = 4'b0000;

        // Release reset
        #10 reset = 0;

        // Test cases
        test_valid_input_positive_overflow();
        test_valid_input_negative_overflow();
        test_valid_input_normal();

        // End simulation
        $display("PASS: [REQ_PREDICTOR_UPDATE]");
        $finish;
    end

    // Task for valid input positive overflow
    task test_valid_input_positive_overflow;
        begin
            // Load initial state
            inStateLoad = 1;
            inPredictSamp = 16'h7FFF; // Set to max positive
            inStepIndex = 7'h00; // Initial step index
            #10 inStateLoad = 0;

            // Provide valid input that causes overflow
            inPCM = 4'b1111; // Example input that causes positive overflow
            inValid = 1;
            #10 inValid = 0; // Deassert valid

            // Wait for output to settle
            #10;

            // Check output
            if (outValid) begin
                if (outSamp !== MAX_POSITIVE_VALUE) begin
                    $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] Expected outSamp to be %0h, got %0h", MAX_POSITIVE_VALUE, outSamp);
                end
            end else begin
                $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] outValid not asserted");
            end
        end
    endtask

    // Task for valid input negative overflow
    task test_valid_input_negative_overflow;
        begin
            // Load initial state
            inStateLoad = 1;
            inPredictSamp = 16'h8000; // Set to max negative
            inStepIndex = 7'h00; // Initial step index
            #10 inStateLoad = 0;

            // Provide valid input that causes negative overflow
            inPCM = 4'b0000; // Example input that causes negative overflow
            inValid = 1;
            #10 inValid = 0; // Deassert valid

            // Wait for output to settle
            #10;

            // Check output
            if (outValid) begin
                if (outSamp !== MAX_NEGATIVE_VALUE) begin
                    $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] Expected outSamp to be %0h, got %0h", MAX_NEGATIVE_VALUE, outSamp);
                end
            end else begin
                $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] outValid not asserted");
            end
        end
    endtask

    // Task for valid input normal
    task test_valid_input_normal;
        begin
            // Load initial state
            inStateLoad = 1;
            inPredictSamp = 16'h0000; // Set to normal value
            inStepIndex = 7'h00; // Initial step index
            #10 inStateLoad = 0;

            // Provide valid input that does not cause overflow
            inPCM = 4'b0101; // Example input that does not cause overflow
            inValid = 1;
            #10 inValid = 0; // Deassert valid

            // Wait for output to settle
            #10;

            // Check output
            if (outValid) begin
                if (outSamp !== 16'h0005) begin // Adjusted expected output based on input
                    $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] Expected outSamp to be %0h, got %0h", 16'h0005, outSamp);
                end
            end else begin
                $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] outValid not asserted");
            end
        end
    endtask

endmodule
