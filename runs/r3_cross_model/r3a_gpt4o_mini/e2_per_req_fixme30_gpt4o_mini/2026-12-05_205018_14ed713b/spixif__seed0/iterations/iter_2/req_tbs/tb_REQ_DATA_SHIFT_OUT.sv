module tb_REQ_DATA_SHIFT_OUT;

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
    wire FWE; // Changed to wire to match DUT output
    wire [7:0] RD;
    reg SS; // Changed to reg to allow assignment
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
        LSB = 0; // Default to MSB first
        Mode = 2'b00; // Default mode
        Rate = 3'b000; // Default rate
        DAV = 0;
        TD = 9'b0;
        MISO = 0;
        SS = 1; // Deassert SS initially

        // Reset DUT
        #(CLK_PERIOD) Rst = 0;
        #(CLK_PERIOD) Rst = 1;

        // Test cases
        lsb_first_shift();
        msb_first_shift();
        mosi_lsb_output();
        mosi_msb_output();
        mosi_lsb_zero();
        mosi_msb_zero();

        // End simulation
        $display("PASS: [REQ_DATA_SHIFT_OUT]");
        $finish;
    end

    // Task for LSB first shift
    task lsb_first_shift;
        begin
            LSB = 1; // Set LSB first
            TD = 9'b101010101; // Example data
            DAV = 1; // Indicate data is available
            SS = 0; // Assert SS low
            #(CLK_PERIOD); // Wait for one clock cycle
            DAV = 0; // Clear DAV

            // Check MOSI output
            for (int i = 0; i < 9; i++) begin
                #(CLK_PERIOD); // Wait for clock edge
                if (MOSI !== TD[i]) begin
                    $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] LSB first shift mismatch at bit %0d", i);
                end
            end
            SS = 1; // Deassert SS after transmission
        end
    endtask

    // Task for MSB first shift
    task msb_first_shift;
        begin
            LSB = 0; // Set MSB first
            TD = 9'b101010101; // Example data
            DAV = 1; // Indicate data is available
            SS = 0; // Assert SS low
            #(CLK_PERIOD); // Wait for one clock cycle
            DAV = 0; // Clear DAV

            // Check MOSI output
            for (int i = 0; i < 9; i++) begin
                #(CLK_PERIOD); // Wait for clock edge
                if (MOSI !== TD[8 - i]) begin
                    $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] MSB first shift mismatch at bit %0d", i);
                end
            end
            SS = 1; // Deassert SS after transmission
        end
    endtask

    // Task for checking MOSI output for LSB first
    task mosi_lsb_output;
        begin
            LSB = 1; // Set LSB first
            TD = 9'b000000001; // Data with only LSB set
            DAV = 1; // Indicate data is available
            SS = 0; // Assert SS low
            #(CLK_PERIOD); // Wait for one clock cycle
            DAV = 0; // Clear DAV

            // Check MOSI output
            for (int i = 0; i < 9; i++) begin
                #(CLK_PERIOD); // Wait for clock edge
                if (MOSI !== TD[i]) begin
                    $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] LSB output mismatch at bit %0d", i);
                end
            end
            SS = 1; // Deassert SS after transmission
        end
    endtask

    // Task for checking MOSI output for MSB first
    task mosi_msb_output;
        begin
            LSB = 0; // Set MSB first
            TD = 9'b100000000; // Data with only MSB set
            DAV = 1; // Indicate data is available
            SS = 0; // Assert SS low
            #(CLK_PERIOD); // Wait for one clock cycle
            DAV = 0; // Clear DAV

            // Check MOSI output
            for (int i = 0; i < 9; i++) begin
                #(CLK_PERIOD); // Wait for clock edge
                if (MOSI !== TD[8 - i]) begin
                    $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] MSB output mismatch at bit %0d", i);
                end
            end
            SS = 1; // Deassert SS after transmission
        end
    endtask

    // Task for checking MOSI output for LSB all zeros
    task mosi_lsb_zero;
        begin
            LSB = 1; // Set LSB first
            TD = 9'b000000000; // All zeros
            DAV = 1; // Indicate data is available
            SS = 0; // Assert SS low
            #(CLK_PERIOD); // Wait for one clock cycle
            DAV = 0; // Clear DAV

            // Check MOSI output
            for (int i = 0; i < 9; i++) begin
                #(CLK_PERIOD); // Wait for clock edge
                if (MOSI !== TD[i]) begin
                    $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] LSB zero output mismatch at bit %0d", i);
                end
            end
            SS = 1; // Deassert SS after transmission
        end
    endtask

    // Task for checking MOSI output for MSB all zeros
    task mosi_msb_zero;
        begin
            LSB = 0; // Set MSB first
            TD = 9'b000000000; // All zeros
            DAV = 1; // Indicate data is available
            SS = 0; // Assert SS low
            #(CLK_PERIOD); // Wait for one clock cycle
            DAV = 0; // Clear DAV

            // Check MOSI output
            for (int i = 0; i < 9; i++) begin
                #(CLK_PERIOD); // Wait for clock edge
                if (MOSI !== TD[8 - i]) begin
                    $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] MSB zero output mismatch at bit %0d", i);
                end
            end
            SS = 1; // Deassert SS after transmission
        end
    endtask

endmodule
