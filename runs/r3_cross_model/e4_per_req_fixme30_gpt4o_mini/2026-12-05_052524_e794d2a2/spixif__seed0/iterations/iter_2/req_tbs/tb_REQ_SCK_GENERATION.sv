module tb_REQ_SCK_GENERATION;

    // Parameters
    localparam CLK_PERIOD = 10; // Clock period for the testbench
    localparam RESET_TIME = 20; // Time to hold reset

    // DUT signals
    reg Rst;
    reg Clk;
    reg LSB;
    reg [1:0] Mode;
    reg [2:0] Rate;
    reg DAV;
    reg [8:0] TD;
    wire FRE;
    wire FWE;
    wire [7:0] RD;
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
        LSB = 0;
        Mode = 2'b00; // Default mode
        Rate = 3'b000; // Default rate
        DAV = 0;
        TD = 9'b0;
        MISO = 1'b0;

        // Apply reset
        #(RESET_TIME);
        Rst = 0;

        // Allow time for DUT to stabilize after reset
        #(CLK_PERIOD);

        // Check SCK idle level
        check_sck_idle_level();

        // Check SCK inverted idle level
        check_sck_inverted_idle();

        // Check SCK toggle event
        check_sck_toggle_event();

        // Check OSR clock active
        check_osr_clock_active();

        // If all checks pass
        $display("PASS: [REQ_SCK_GENERATION]");
        $finish;
    end

    // Task to check SCK idle level
    task check_sck_idle_level();
        // Wait for reset to deassert
        @(negedge Rst);
        #1; // Small delay to ensure SCK is stable
        if (SCK !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_SCK_GENERATION] SCK idle level is incorrect after reset.");
        end
    endtask

    // Task to check SCK inverted idle level
    task check_sck_inverted_idle();
        // Set Mode to 2'b01 (inverted idle)
        Mode = 2'b01;
        #1; // Small delay to ensure SCK is stable
        if (SCK !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_SCK_GENERATION] SCK inverted idle level is incorrect.");
        end
    endtask

    // Task to check SCK toggle event
    task check_sck_toggle_event();
        // Set Mode and Rate for toggling
        Mode = 2'b00; // Normal mode
        Rate = 3'b001; // Set rate to a known value
        DAV = 1; // Indicate data is available
        TD = 9'b101010101; // Sample data

        // Wait for a few clock cycles to observe toggling
        repeat (10) @(posedge Clk);
        // Check if SCK has toggled
        if (SCK === 1'b0) begin
            $fatal(1, "FAIL: [REQ_SCK_GENERATION] SCK did not toggle as expected.");
        end
    endtask

    // Task to check OSR clock active
    task check_osr_clock_active();
        // Set DAV high to trigger OSR clock
        DAV = 1;
        #1; // Small delay to ensure SCK is stable
        if (SCK !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_SCK_GENERATION] OSR clock is not active when DAV is high.");
        end
        DAV = 0; // Reset DAV
    endtask

endmodule
