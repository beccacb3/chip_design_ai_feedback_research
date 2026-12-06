module tb_REQ_STEP_DELTA_LOOKUP;

    // Parameters
    localparam CLK_PERIOD = 10;
    
    // DUT signals
    reg         clock;
    reg         reset;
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
        inValid = 0;
        inStateLoad = 0;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'h00;
        #(CLK_PERIOD);
        
        // Release reset
        reset = 0;
        #(CLK_PERIOD);

        // Test cases for delta codes 0 to 7
        check_delta(4'b0000, -1); // delta_code_0
        check_delta(4'b0001, -1); // delta_code_1
        check_delta(4'b0010, -1); // delta_code_2
        check_delta(4'b0011, -1); // delta_code_3
        check_delta(4'b0100, 2);   // delta_code_4
        check_delta(4'b0101, 4);   // delta_code_5
        check_delta(4'b0110, 6);   // delta_code_6
        check_delta(4'b0111, 8);   // delta_code_7

        // End simulation
        $display("PASS: [REQ_STEP_DELTA_LOOKUP]");
        $finish;
    end

    // Task to check delta values
    task check_delta(input logic [3:0] code, input int expected_delta);
        int delta_value;
        begin
            // Set input values
            inPCM = code;
            inValid = 1;
            #(CLK_PERIOD); // Wait for the DUT to process
            #(CLK_PERIOD); // Additional wait for output to settle

            // Check output
            if (outValid) begin
                // Calculate delta based on the input code
                case (code)
                    4'b0000, 4'b0001, 4'b0010, 4'b0011: delta_value = 31; // -1
                    4'b0100: delta_value = 2;
                    4'b0101: delta_value = 4;
                    4'b0110: delta_value = 6;
                    4'b0111: delta_value = 8;
                    default: delta_value = 0; // Should not happen
                endcase

                // Check if the calculated delta matches the expected delta
                if (delta_value != expected_delta) begin
                    $fatal(1, "FAIL: [REQ_STEP_DELTA_LOOKUP] Expected delta %0d, got %0d for code %b", expected_delta, delta_value, code);
                end
            end else begin
                $fatal(1, "FAIL: [REQ_STEP_DELTA_LOOKUP] Output not valid for code %b", code);
            end

            // Reset inValid for the next test
            inValid = 0;
            #(CLK_PERIOD); // Wait for the next clock cycle
        end
    endtask

endmodule
