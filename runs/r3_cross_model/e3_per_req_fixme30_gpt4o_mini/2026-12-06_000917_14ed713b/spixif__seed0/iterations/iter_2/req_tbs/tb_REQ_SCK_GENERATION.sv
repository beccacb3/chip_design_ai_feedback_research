module tb_REQ_SCK_GENERATION;

    // Parameters
    localparam CLK_PERIOD = 10; // Clock period for the testbench
    localparam RESET_TIME = 5;  // Reset time
    localparam STABILIZATION_TIME = 10; // Time to stabilize after reset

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

    // Reset and stimulus generation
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
        #(RESET_TIME) Rst = 0;
        #(RESET_TIME) Rst = 1;

        // Wait for stabilization after reset
        #(STABILIZATION_TIME);

        // Test cases
        test_sck_generation();
        
        // End simulation
        $display("PASS: [REQ_SCK_GENERATION]");
        $finish;
    end

    // Test SCK generation scenarios
    task test_sck_generation();
        // Test idle level of SCK
        check_sck_idle_level();

        // Test inverted idle level of SCK
        check_sck_inverted_idle();

        // Test SCK toggle event
        check_sck_toggle_event();

        // Test OSR clock active
        check_osr_clock_active();
    endtask

    // Check SCK idle level
    task check_sck_idle_level();
        // Set mode and rate
        Mode = 2'b00; // SPI mode 0
        Rate = 3'b000; // Minimum rate
        #(STABILIZATION_TIME); // Wait for reset to settle

        // Check SCK idle level
        if (SCK !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_SCK_GENERATION] SCK idle level should be low.");
        end
    endtask

    // Check SCK inverted idle level
    task check_sck_inverted_idle();
        // Set mode and rate
        Mode = 2'b10; // SPI mode 2
        Rate = 3'b000; // Minimum rate
        #(STABILIZATION_TIME); // Wait for reset to settle

        // Check SCK idle level
        if (SCK !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_SCK_GENERATION] SCK idle level should be high in mode 2.");
        end
    endtask

    // Check SCK toggle event
    task check_sck_toggle_event();
        // Set mode and rate
        Mode = 2'b00; // SPI mode 0
        Rate = 3'b001; // Set a rate that allows toggling
        #(STABILIZATION_TIME); // Wait for reset to settle

        // Enable data available
        DAV = 1;
        TD = 9'b101010101; // Sample data

        // Wait for a few clock cycles to observe SCK toggling
        #(CLK_PERIOD * 10);

        // Check if SCK toggled
        if (SCK === 1'b0) begin
            $fatal(1, "FAIL: [REQ_SCK_GENERATION] SCK did not toggle as expected.");
        end
    endtask

    // Check OSR clock active
    task check_osr_clock_active();
        // Set mode and rate
        Mode = 2'b00; // SPI mode 0
        Rate = 3'b001; // Set a rate that allows toggling
        #(STABILIZATION_TIME); // Wait for reset to settle

        // Enable data available
        DAV = 1;
        TD = 9'b101010101; // Sample data

        // Wait for a few clock cycles to observe OSR clock activity
        #(CLK_PERIOD * 10);

        // Check if FRE is asserted after data transmission
        if (FRE !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_SCK_GENERATION] FRE should be asserted after data transmission.");
        end
    endtask

endmodule
