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

    // Reset and stimulus generation
    initial begin
        // Initialize signals
        Rst = 1;
        LSB = 0;
        Mode = 2'b00; // SPI mode 0
        Rate = 3'b000; // Default rate
        DAV = 0;
        TD = 9'b0;
        MISO = 8'b0;

        // Release reset
        #(CLK_PERIOD) Rst = 0;
        #(CLK_PERIOD) Rst = 1;

        // Test scenarios
        frame_complete_with_data();
        frame_complete_no_data();
        ss_deasserted();

        // End simulation
        $display("PASS: [REQ_FRAME_COMPLETION]");
        $finish;
    end

    // Task for frame completion with data
    task frame_complete_with_data();
        // Prepare data for transmission
        TD = 9'b101010101; // Example data
        DAV = 1; // Indicate data is available
        #(CLK_PERIOD); // Wait for a clock cycle

        // Assert load signal
        // Assuming Ld is internally controlled by DAV
        #(CLK_PERIOD);
        DAV = 0; // Clear DAV after loading

        // Wait for frame completion
        wait(FRE == 1);
        // Check FRE is asserted
        if (FRE !== 1) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FRE not asserted after data transmission.");
        end

        // Check SS is deasserted
        if (SS !== 1) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] SS not deasserted after data transmission.");
        end

        // Check received data
        // Assuming MISO is driven by the DUT or a testbench stimulus
        // Here we simulate a response from the slave
        MISO = 8'b01010101; // Example received data
        #(CLK_PERIOD); // Wait for a clock cycle

        // Check if FWE is asserted
        if (FWE !== 1) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FWE not asserted after data reception.");
        end
    endtask

    // Task for frame completion with no data
    task frame_complete_no_data();
        // Prepare data for transmission
        TD = 9'b0; // No data
        DAV = 1; // Indicate data is available
        #(CLK_PERIOD); // Wait for a clock cycle

        // Assert load signal
        #(CLK_PERIOD);
        DAV = 0; // Clear DAV after loading

        // Wait for frame completion
        wait(FRE == 1);
        // Check FRE is asserted
        if (FRE !== 1) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FRE not asserted after data transmission with no data.");
        end

        // Check SS is deasserted
        if (SS !== 1) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] SS not deasserted after data transmission with no data.");
        end
    endtask

    // Task for checking SS deassertion
    task ss_deasserted();
        // Prepare data for transmission
        TD = 9'b111111111; // Example data
        DAV = 1; // Indicate data is available
        #(CLK_PERIOD); // Wait for a clock cycle

        // Assert load signal
        #(CLK_PERIOD);
        DAV = 0; // Clear DAV after loading

        // Wait for frame completion
        wait(FRE == 1);
        // Check FRE is asserted
        if (FRE !== 1) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FRE not asserted after data transmission.");
        end

        // Check SS is deasserted
        if (SS !== 1) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] SS not deasserted after data transmission.");
        end
    endtask

endmodule
