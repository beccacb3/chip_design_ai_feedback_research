module tb_REQ_FRAME_COMPLETION;

    // Parameters
    localparam CLK_PERIOD = 10; // Clock period in time units

    // DUT signals
    reg Rst;
    reg Clk;
    reg LSB;
    reg [1:0] Mode;
    reg [2:0] Rate;
    reg DAV;
    reg [8:0] TD;
    reg MISO;
    wire FRE;
    wire FWE;
    wire [7:0] RD;
    wire SS;
    wire SCK;
    wire MOSI;

    // Instantiate the DUT
    SPIxIF dut (
        .Rst(Rst),
        .Clk(Clk),
        .LSB(LSB),
        .Mode(Mode),
        .Rate(Rate),
        .DAV(DAV),
        .TD(TD),
        .MISO(MISO),
        .FRE(FRE),
        .FWE(FWE),
        .RD(RD),
        .SS(SS),
        .SCK(SCK),
        .MOSI(MOSI)
    );

    // Clock generation
    initial begin
        Clk = 0;
        forever #(CLK_PERIOD / 2) Clk = ~Clk;
    end

    // Test procedure
    initial begin
        // Initialize signals
        Rst = 1;
        LSB = 0;
        Mode = 2'b00; // SPI mode 0
        Rate = 3'b000; // Minimum rate
        DAV = 0;
        TD = 9'b0;
        MISO = 1'b0;

        // Reset DUT
        #(CLK_PERIOD) Rst = 0;
        #(CLK_PERIOD) Rst = 1;

        // Test case 1: Frame complete with data
        test_frame_complete_with_data();

        // Test case 2: Frame complete with no data
        test_frame_complete_no_data();

        // Test case 3: SS deasserted
        test_ss_deasserted();

        // If all tests pass
        $display("PASS: [REQ_FRAME_COMPLETION]");
        $finish;
    end

    // Task to test frame completion with data
    task test_frame_complete_with_data();
        // Setup
        TD = 9'b101010101; // Example data
        DAV = 1; // Data available
        #(CLK_PERIOD); // Wait for a clock cycle

        // Assert load signal (simulate Ld_OSR)
        #(CLK_PERIOD); // Allow time for DUT to process

        // Check if FRE is asserted
        if (!FRE) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Frame not completed with data.");
        end

        // Check if SS is deasserted
        #(CLK_PERIOD); // Allow time for SS to settle
        if (SS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] SS not deasserted after frame completion.");
        end
    endtask

    // Task to test frame completion with no data
    task test_frame_complete_no_data();
        // Setup
        DAV = 0; // No data available
        #(CLK_PERIOD); // Wait for a clock cycle

        // Assert load signal (simulate Ld_OSR)
        #(CLK_PERIOD); // Allow time for DUT to process

        // Check if FRE is not asserted
        if (FRE) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Frame completed with no data.");
        end

        // Check if SS is deasserted
        #(CLK_PERIOD); // Allow time for SS to settle
        if (SS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] SS not deasserted after no data frame.");
        end
    endtask

    // Task to test SS deasserted
    task test_ss_deasserted();
        // Setup
        TD = 9'b111111111; // Example data
        DAV = 1; // Data available
        #(CLK_PERIOD); // Wait for a clock cycle

        // Assert load signal (simulate Ld_OSR)
        #(CLK_PERIOD); // Allow time for DUT to process

        // Check if FRE is asserted
        if (!FRE) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Frame not completed with data.");
        end

        // Check if SS is deasserted
        #(CLK_PERIOD); // Allow time for SS to settle
        if (SS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] SS not deasserted after frame completion.");
        end
    endtask

endmodule
