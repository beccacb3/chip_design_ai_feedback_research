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
    wire [7:0] RD;
    wire FRE;
    wire FWE;
    wire SS;
    wire SCK;
    wire MOSI;
    reg MISO;

    // Instantiate the DUT
    SPIxIF dut (
        .Rst(Rst),
        .Clk(Clk),
        .LSB(LSB),
        .Mode(Mode),
        .Rate(Rate),
        .DAV(DAV),
        .TD(TD),
        .FRE(FRE),
        .FWE(FWE),
        .RD(RD),
        .SS(SS),
        .SCK(SCK),
        .MOSI(MOSI),
        .MISO(MISO)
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
        LSB = 0; // MSB first
        Mode = 2'b00; // SPI mode 0
        Rate = 3'b000; // Default rate
        DAV = 0;
        TD = 9'b0;
        MISO = 8'b10101010; // Example data from slave

        // Reset DUT
        #(CLK_PERIOD) Rst = 0; // Release reset
        #(CLK_PERIOD) Rst = 1; // Assert reset again to ensure initialization

        // Test case 1: Frame complete with data
        test_frame_complete_with_data();

        // Test case 2: Frame complete with no data
        test_frame_complete_no_data();

        // Test case 3: SS deasserted
        test_ss_deasserted();

        // End simulation
        $display("PASS: [REQ_FRAME_COMPLETION]");
        $finish;
    end

    // Task to reset DUT
    task reset_dut();
        begin
            Rst = 1;
            #(CLK_PERIOD);
            Rst = 0;
            #(CLK_PERIOD);
            Rst = 1;
            #(CLK_PERIOD);
        end
    endtask

    // Task to test frame completion with data
    task test_frame_complete_with_data();
        reset_dut(); // Reset before test
        TD = 9'b101010101; // Example data to send
        DAV = 1; // Indicate data is available
        #(CLK_PERIOD); // Wait for one clock cycle

        // Wait for frame completion
        wait(FRE == 1);
        #(CLK_PERIOD); // Allow time for DUT to settle

        // Check FRE is asserted
        if (FRE !== 1) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Frame not completed with data.");
        end

        // Check SS is deasserted
        if (SS !== 1) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] SS not deasserted after frame completion.");
        end

        // Reset signals for next test
        DAV = 0;
        #(CLK_PERIOD);
    endtask

    // Task to test frame completion with no data
    task test_frame_complete_no_data();
        reset_dut(); // Reset before test
        TD = 9'b0; // No data to send
        DAV = 1; // Indicate data is available
        #(CLK_PERIOD); // Wait for one clock cycle

        // Wait for frame completion
        wait(FRE == 1);
        #(CLK_PERIOD); // Allow time for DUT to settle

        // Check FRE is asserted
        if (FRE !== 1) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Frame not completed with no data.");
        end

        // Check SS is deasserted
        if (SS !== 1) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] SS not deasserted after frame completion.");
        end

        // Reset signals for next test
        DAV = 0;
        #(CLK_PERIOD);
    endtask

    // Task to test SS deasserted
    task test_ss_deasserted();
        reset_dut(); // Reset before test
        TD = 9'b111111111; // Example data to send
        DAV = 1; // Indicate data is available
        #(CLK_PERIOD); // Wait for one clock cycle

        // Wait for frame completion
        wait(FRE == 1);
        #(CLK_PERIOD); // Allow time for DUT to settle

        // Check FRE is asserted
        if (FRE !== 1) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Frame not completed with data.");
        end

        // Check SS is deasserted
        if (SS !== 1) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] SS not deasserted after frame completion.");
        end

        // Reset signals for next test
        DAV = 0;
        #(CLK_PERIOD);
    endtask

endmodule
