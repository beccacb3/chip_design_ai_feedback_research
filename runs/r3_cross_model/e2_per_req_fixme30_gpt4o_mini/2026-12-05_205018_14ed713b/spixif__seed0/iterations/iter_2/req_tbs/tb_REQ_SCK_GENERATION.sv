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

        // Allow some time for DUT to stabilize after reset
        #(CLK_PERIOD * 2);

        // Test SCK idle level
        check_sck_idle_level();

        // Test SCK inverted idle
        check_sck_inverted_idle();

        // Test SCK toggle event
        check_sck_toggle_event();

        // Test OSR clock active
        check_osr_clock_active();

        // If all checks pass
        $display("PASS: [REQ_SCK_GENERATION]");
        $finish;
    end

    // Check SCK idle level
    task check_sck_idle_level();
        // Wait for reset to deassert
        @(negedge Rst);
        #1; // Wait for a delta cycle
        if (SCK !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_SCK_GENERATION] SCK should be idle low after reset.");
        end
    endtask

    // Check SCK inverted idle
    task check_sck_inverted_idle();
        // Set Mode to inverted clock
        Mode = 2'b01; // Example mode that inverts clock
        #1; // Wait for a delta cycle
        // Allow time for DUT to respond
        #(CLK_PERIOD * 2);
        if (SCK !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_SCK_GENERATION] SCK should be idle high in inverted mode.");
        end
    endtask

    // Check SCK toggle event
    task check_sck_toggle_event();
        // Set Mode and Rate for clock generation
        Mode = 2'b00; // Normal mode
        Rate = 3'b001; // Example rate
        DAV = 1; // Indicate data is available
        #1; // Wait for a delta cycle
        // Allow time for DUT to respond
        #(CLK_PERIOD * 2);
        // Wait for a few clock cycles to observe toggling
        repeat (5) @(posedge Clk);
        if (SCK === 1'b0) begin
            $fatal(1, "FAIL: [REQ_SCK_GENERATION] SCK should toggle high during transmission.");
        end
        repeat (5) @(posedge Clk);
        if (SCK === 1'b1) begin
            $fatal(1, "FAIL: [REQ_SCK_GENERATION] SCK should toggle low during transmission.");
        end
    endtask

    // Check OSR clock active
    task check_osr_clock_active();
        // Set DAV to indicate data is available
        DAV = 1;
        #1; // Wait for a delta cycle
        // Allow time for DUT to respond
        #(CLK_PERIOD * 2);
        // Check if the output shift register clock is active
        if (SCK === 1'b0) begin
            $fatal(1, "FAIL: [REQ_SCK_GENERATION] OSR clock should be active when DAV is high.");
        end
    endtask

endmodule
