module tb_REQ_DATA_SHIFT_IN;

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
    wire FRE;
    reg FWE;
    wire [7:0] RD;
    reg SS;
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
        LSB = 1; // LSB-first
        Mode = 2'b00; // SPI mode 0
        Rate = 3'b000; // Default rate
        DAV = 0;
        TD = 9'b0;
        FWE = 0;
        SS = 1; // SS inactive
        MISO = 0; // Default MISO value

        // Release reset
        #(CLK_PERIOD) Rst = 0;

        // Test cases
        lsb_first_capture();
        msb_first_capture();
        miso_captured_high();
        miso_captured_low();

        // End simulation
        $display("PASS: [REQ_DATA_SHIFT_IN]");
        $finish;
    end

    // LSB-first capture test
    task lsb_first_capture;
        begin
            // Prepare data for LSB-first capture
            TD = 9'b000000001; // Data to send
            DAV = 1; // Indicate data is available
            SS = 0; // Activate slave select
            #(CLK_PERIOD); // Wait for one clock cycle

            // Simulate clock cycles for data shifting
            repeat (9) begin
                #(CLK_PERIOD);
                MISO = TD[0]; // Capture the LSB
                TD = {1'b0, TD[8:1]}; // Shift data
            end

            // Deactivate slave select
            SS = 1;
            DAV = 0; // Clear data available
            #(CLK_PERIOD); // Wait for one clock cycle

            // Check received data
            if (RD !== 8'b00000001) begin
                $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] LSB-first capture failed. Expected RD = 00000001, got RD = %b", RD);
            end
        end
    endtask

    // MSB-first capture test
    task msb_first_capture;
        begin
            // Prepare data for MSB-first capture
            LSB = 0; // MSB-first
            TD = 9'b100000000; // Data to send
            DAV = 1; // Indicate data is available
            SS = 0; // Activate slave select
            #(CLK_PERIOD); // Wait for one clock cycle

            // Simulate clock cycles for data shifting
            repeat (9) begin
                #(CLK_PERIOD);
                MISO = TD[8]; // Capture the MSB
                TD = {TD[7:0], 1'b0}; // Shift data
            end

            // Deactivate slave select
            SS = 1;
            DAV = 0; // Clear data available
            #(CLK_PERIOD); // Wait for one clock cycle

            // Check received data
            if (RD !== 8'b10000000) begin
                $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] MSB-first capture failed. Expected RD = 10000000, got RD = %b", RD);
            end
        end
    endtask

    // MISO captured high test
    task miso_captured_high;
        begin
            // Prepare data for MISO captured high
            LSB = 1; // LSB-first
            TD = 9'b000000001; // Data to send
            DAV = 1; // Indicate data is available
            SS = 0; // Activate slave select
            #(CLK_PERIOD); // Wait for one clock cycle

            // Simulate clock cycles for data shifting
            repeat (9) begin
                #(CLK_PERIOD);
                MISO = 1; // Simulate MISO high
                TD = {1'b0, TD[8:1]}; // Shift data
            end

            // Deactivate slave select
            SS = 1;
            DAV = 0; // Clear data available
            #(CLK_PERIOD); // Wait for one clock cycle

            // Check received data
            if (RD !== 8'b11111111) begin
                $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] MISO captured high failed. Expected RD = 11111111, got RD = %b", RD);
            end
        end
    endtask

    // MISO captured low test
    task miso_captured_low;
        begin
            // Prepare data for MISO captured low
            LSB = 1; // LSB-first
            TD = 9'b000000001; // Data to send
            DAV = 1; // Indicate data is available
            SS = 0; // Activate slave select
            #(CLK_PERIOD); // Wait for one clock cycle

            // Simulate clock cycles for data shifting
            repeat (9) begin
                #(CLK_PERIOD);
                MISO = 0; // Simulate MISO low
                TD = {1'b0, TD[8:1]}; // Shift data
            end

            // Deactivate slave select
            SS = 1;
            DAV = 0; // Clear data available
            #(CLK_PERIOD); // Wait for one clock cycle

            // Check received data
            if (RD !== 8'b00000000) begin
                $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] MISO captured low failed. Expected RD = 00000000, got RD = %b", RD);
            end
        end
    endtask

endmodule
