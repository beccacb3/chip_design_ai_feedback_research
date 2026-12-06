`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET_INIT =====
module tb_REQ_RESET_INIT;
    reg __req_done = 1'b0;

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
        Rst = 0;
        LSB = 0;
        Mode = 2'b00;
        Rate = 3'b000;
        DAV = 0;
        TD = 9'b0;
        MISO = 0;

        // Apply reset
        Rst = 1;
        #(CLK_PERIOD);
        Rst = 0;
        #(3 * CLK_PERIOD); // Wait for additional clock cycles for stabilization

        // Check initial state after reset
        check_initial_state();

        // End simulation
        $display("PASS: [REQ_RESET_INIT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to check initial state
    task check_initial_state;
        // Local variables for expected values
        reg expected_FRE;
        reg expected_FWE;
        reg expected_SS;
        reg expected_SCK;
        reg [7:0] expected_RD;

        // Expected values
        expected_FRE = 0;
        expected_FWE = 0;
        expected_SS = 1; // SS should be high after reset
        expected_SCK = 0; // SCK should be low after reset
        expected_RD = 8'b0; // RD should be zero after reset

        // Check FRE
        if (FRE !== expected_FRE) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] FRE is not initialized to 0"); end

        // Check FWE
        if (FWE !== expected_FWE) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] FWE is not initialized to 0"); end

        // Check SS
        if (SS !== expected_SS) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] SS is not initialized to 1"); end

        // Check SCK
        if (SCK !== expected_SCK) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] SCK is not initialized to 0"); end

        // Check RD
        if (RD !== expected_RD) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] RD is not initialized to 0"); end
    endtask

endmodule

// ===== Requirement Group: REQ_LOAD_AND_START =====
module tb_REQ_LOAD_AND_START;
    reg __req_done = 1'b0;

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

        // Reset DUT
        #(CLK_PERIOD) Rst = 0; // Release reset
        #(CLK_PERIOD) Rst = 1; // Assert reset again

        // Test scenarios
        test_new_data_available();
        test_load_with_read_bit();
        test_load_with_write_bit();
        test_idle_without_data();

        // End simulation
        $display("PASS: [REQ_LOAD_AND_START]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Test new data available scenario
    task test_new_data_available();
        // Prepare data
        TD = 9'b000000001; // Example data
        DAV = 1; // Assert DAV
        #(CLK_PERIOD); // Wait for one clock cycle

        // Check if SS is asserted (low)
        if (SS !== 1'b0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] SS should be low when DAV is high."); end

        // Wait for DUT to process
        #(CLK_PERIOD); 

        // Check if FRE is asserted
        if (FRE !== 1'b1) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] FRE should be asserted when data is loaded."); end

        // Check if FWE is asserted
        if (FWE !== 1'b0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] FWE should not be asserted yet."); end

        // Reset signals
        DAV = 0; // Deassert DAV
        #(CLK_PERIOD); // Wait for one clock cycle
    endtask

    // Test load with read bit scenario
    task test_load_with_read_bit();
        // Prepare data
        TD = 9'b100000001; // Read operation
        DAV = 1; // Assert DAV
        #(CLK_PERIOD); // Wait for one clock cycle

        // Check if SS is asserted (low)
        if (SS !== 1'b0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] SS should be low when DAV is high."); end

        // Wait for DUT to process
        #(CLK_PERIOD); 

        // Check if FRE is asserted
        if (FRE !== 1'b1) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] FRE should be asserted when data is loaded."); end

        // Check if read enable is asserted
        if (dut.RdEn !== 1'b1) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] RdEn should be asserted for read operation."); end

        // Reset signals
        DAV = 0; // Deassert DAV
        #(CLK_PERIOD); // Wait for one clock cycle
    endtask

    // Test load with write bit scenario
    task test_load_with_write_bit();
        // Prepare data
        TD = 9'b000000001; // Write operation
        DAV = 1; // Assert DAV
        #(CLK_PERIOD); // Wait for one clock cycle

        // Check if SS is asserted (low)
        if (SS !== 1'b0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] SS should be low when DAV is high."); end

        // Wait for DUT to process
        #(CLK_PERIOD); 

        // Check if FRE is asserted
        if (FRE !== 1'b1) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] FRE should be asserted when data is loaded."); end

        // Check if read enable is not asserted
        if (dut.RdEn !== 1'b0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] RdEn should not be asserted for write operation."); end

        // Reset signals
        DAV = 0; // Deassert DAV
        #(CLK_PERIOD); // Wait for one clock cycle
    endtask

    // Test idle without data scenario
    task test_idle_without_data();
        // Ensure DAV is low
        DAV = 0; // Deassert DAV
        #(CLK_PERIOD); // Wait for one clock cycle

        // Check if SS remains high
        if (SS !== 1'b1) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] SS should be high when DAV is low."); end

        // Check if FRE is not asserted
        if (FRE !== 1'b0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] FRE should not be asserted when idle."); end

        // Check if FWE is not asserted
        if (FWE !== 1'b0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] FWE should not be asserted when idle."); end
    endtask

endmodule

// ===== Requirement Group: REQ_SCK_GENERATION =====
module tb_REQ_SCK_GENERATION;
    reg __req_done = 1'b0;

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
        begin __req_done = 1'b1; wait (!__req_done); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCK_GENERATION] SCK idle level should be low."); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCK_GENERATION] SCK idle level should be high in mode 2."); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCK_GENERATION] SCK did not toggle as expected."); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCK_GENERATION] FRE should be asserted after data transmission."); end
        end
    endtask

endmodule

// ===== Requirement Group: REQ_DATA_SHIFT_OUT =====
module tb_REQ_DATA_SHIFT_OUT;
    reg __req_done = 1'b0;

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
    wire FWE; // Changed to wire to match DUT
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
        LSB = 0; // Default to MSB first
        Mode = 2'b00; // Default mode
        Rate = 3'b000; // Default rate
        DAV = 0;
        TD = 9'b0;
        MISO = 0;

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
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task for LSB first shift
    task lsb_first_shift();
        LSB = 1; // Set LSB first
        TD = 9'b101010101; // Example data
        DAV = 1; // Indicate data is available
        #(CLK_PERIOD) DAV = 0; // Clear DAV after one clock

        // Wait for FRE to be asserted
        wait(FRE);
        // Check MOSI output
        for (int i = 0; i < 9; i++) begin
            #(CLK_PERIOD) if (MOSI !== TD[i]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] LSB first shift mismatch at bit %0d: expected %0b, got %0b", i, TD[i], MOSI); end
            end
        end
    endtask

    // Task for MSB first shift
    task msb_first_shift();
        LSB = 0; // Set MSB first
        TD = 9'b101010101; // Example data
        DAV = 1; // Indicate data is available
        #(CLK_PERIOD) DAV = 0; // Clear DAV after one clock

        // Wait for FRE to be asserted
        wait(FRE);
        // Check MOSI output
        for (int i = 0; i < 9; i++) begin
            #(CLK_PERIOD) if (MOSI !== TD[8-i]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] MSB first shift mismatch at bit %0d: expected %0b, got %0b", i, TD[8-i], MOSI); end
            end
        end
    endtask

    // Task for MOSI LSB output
    task mosi_lsb_output();
        LSB = 1; // Set LSB first
        TD = 9'b000000001; // Data with LSB set
        DAV = 1; // Indicate data is available
        #(CLK_PERIOD) DAV = 0; // Clear DAV after one clock

        // Wait for FRE to be asserted
        wait(FRE);
        // Check MOSI output
        #(CLK_PERIOD) if (MOSI !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] LSB output mismatch: expected 1, got %0b", MOSI); end
        end
    endtask

    // Task for MOSI MSB output
    task mosi_msb_output();
        LSB = 0; // Set MSB first
        TD = 9'b100000000; // Data with MSB set
        DAV = 1; // Indicate data is available
        #(CLK_PERIOD) DAV = 0; // Clear DAV after one clock

        // Wait for FRE to be asserted
        wait(FRE);
        // Check MOSI output
        #(CLK_PERIOD) if (MOSI !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] MSB output mismatch: expected 1, got %0b", MOSI); end
        end
    endtask

    // Task for MOSI LSB zero
    task mosi_lsb_zero();
        LSB = 1; // Set LSB first
        TD = 9'b000000000; // All bits zero
        DAV = 1; // Indicate data is available
        #(CLK_PERIOD) DAV = 0; // Clear DAV after one clock

        // Wait for FRE to be asserted
        wait(FRE);
        // Check MOSI output
        for (int i = 0; i < 9; i++) begin
            #(CLK_PERIOD) if (MOSI !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] LSB zero output mismatch at bit %0d: expected 0, got %0b", i, MOSI); end
            end
        end
    endtask

    // Task for MOSI MSB zero
    task mosi_msb_zero();
        LSB = 0; // Set MSB first
        TD = 9'b000000000; // All bits zero
        DAV = 1; // Indicate data is available
        #(CLK_PERIOD) DAV = 0; // Clear DAV after one clock

        // Wait for FRE to be asserted
        wait(FRE);
        // Check MOSI output
        for (int i = 0; i < 9; i++) begin
            #(CLK_PERIOD) if (MOSI !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] MSB zero output mismatch at bit %0d: expected 0, got %0b", i, MOSI); end
            end
        end
    endtask

endmodule

// ===== Requirement Group: REQ_DATA_SHIFT_IN =====
module tb_REQ_DATA_SHIFT_IN;
    reg __req_done = 1'b0;

    // Parameters
    localparam CLK_PERIOD = 10; // Clock period in time units

    // DUT Signals
    reg Rst;
    reg Clk;
    reg LSB;
    reg [1:0] Mode;
    reg [2:0] Rate;
    reg DAV;
    reg [8:0] TD;
    wire FRE;
    wire FWE; // Changed to wire
    wire [7:0] RD;
    wire SS; // Changed to wire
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
        MISO = 0;

        // Reset DUT
        #(CLK_PERIOD) Rst = 0; // Release reset
        #(CLK_PERIOD) Rst = 1; // Assert reset again
        #(CLK_PERIOD); // Allow time for DUT to stabilize

        // Test LSB-first capture
        lsb_first_capture();

        // Test MSB-first capture
        msb_first_capture();

        // Test MISO captured high
        miso_captured_high();

        // Test MISO captured low
        miso_captured_low();

        // If all tests pass
        $display("PASS: [REQ_DATA_SHIFT_IN]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task for LSB-first capture
    task lsb_first_capture;
        begin
            // Prepare data to send
            TD = 9'b000000001; // Sending 1
            DAV = 1; // Data available
            #(CLK_PERIOD); // Wait for one clock cycle
            DAV = 0; // Clear DAV

            // Simulate clock cycles for data capture
            repeat (9) begin
                #(CLK_PERIOD);
                MISO = TD[0]; // Capture LSB
                TD = TD >> 1; // Shift right for next bit
            end

            // Check received data
            if (RD !== 8'b00000001) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] LSB-first capture failed"); end
            end
        end
    endtask

    // Task for MSB-first capture
    task msb_first_capture;
        begin
            // Prepare data to send
            TD = 9'b100000000; // Sending 128
            LSB = 0; // MSB-first
            DAV = 1; // Data available
            #(CLK_PERIOD); // Wait for one clock cycle
            DAV = 0; // Clear DAV

            // Simulate clock cycles for data capture
            repeat (9) begin
                #(CLK_PERIOD);
                MISO = TD[8]; // Capture MSB
                TD = TD << 1; // Shift left for next bit
            end

            // Check received data
            if (RD !== 8'b10000000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] MSB-first capture failed"); end
            end
        end
    endtask

    // Task for MISO captured high
    task miso_captured_high;
        begin
            // Prepare data to send
            TD = 9'b000000001; // Sending 1
            DAV = 1; // Data available
            #(CLK_PERIOD); // Wait for one clock cycle
            DAV = 0; // Clear DAV

            // Simulate clock cycles for data capture
            repeat (9) begin
                #(CLK_PERIOD);
                MISO = 1; // Simulate MISO high
            end

            // Check received data
            if (RD !== 8'b11111111) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] MISO captured high failed"); end
            end
        end
    endtask

    // Task for MISO captured low
    task miso_captured_low;
        begin
            // Prepare data to send
            TD = 9'b000000001; // Sending 1
            DAV = 1; // Data available
            #(CLK_PERIOD); // Wait for one clock cycle
            DAV = 0; // Clear DAV

            // Simulate clock cycles for data capture
            repeat (9) begin
                #(CLK_PERIOD);
                MISO = 0; // Simulate MISO low
            end

            // Check received data
            if (RD !== 8'b00000000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] MISO captured low failed"); end
            end
        end
    endtask

endmodule

// ===== Requirement Group: REQ_BIT_COUNTING =====
module tb_REQ_BIT_COUNTING;
    reg __req_done = 1'b0;

    // Parameters
    localparam CLK_PERIOD = 10; // Clock period in time units

    // DUT Signals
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

    // DUT Instance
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

    // Clock Generation
    initial begin
        Clk = 0;
        forever #(CLK_PERIOD / 2) Clk = ~Clk;
    end

    // Test Procedure
    initial begin
        // Initialize signals
        Rst = 1;
        LSB = 0;
        Mode = 2'b00;
        Rate = 3'b000;
        DAV = 0;
        TD = 9'b0;
        MISO = 1'b0;

        // Reset DUT
        #(CLK_PERIOD) Rst = 0; // Release reset
        #(CLK_PERIOD) Rst = 1; // Assert reset again

        // Test Case 1: Bit Counter Reset
        test_bit_counter_reset();

        // Test Case 2: Bit Counter Decrement
        test_bit_counter_decrement();

        // Test Case 3: Terminal Count Reached
        test_terminal_count_reached();

        // If all tests pass
        $display("PASS: [REQ_BIT_COUNTING]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to test bit counter reset
    task test_bit_counter_reset();
        // Prepare for a new transfer
        TD = 9'b101010101; // Example data
        DAV = 1; // Indicate data is available
        #(CLK_PERIOD) DAV = 0; // Clear DAV

        // Assert load signal
        @(posedge Clk);
        // Wait for the load signal to be processed
        @(posedge Clk);
        if (dut.BitCnt !== 7) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] Bit counter did not reset to 7 on new transfer."); end
        end
    endtask

    // Task to test bit counter decrement
    task test_bit_counter_decrement();
        // Prepare for a new transfer
        TD = 9'b101010101; // Example data
        DAV = 1; // Indicate data is available
        #(CLK_PERIOD) DAV = 0; // Clear DAV

        // Assert load signal
        @(posedge Clk);
        // Wait for clock cycles to decrement
        repeat (8) begin
            @(posedge Clk);
            // Check the counter value after each decrement
            if (dut.BitCnt !== (7 - $time / CLK_PERIOD)) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] Bit counter did not decrement correctly."); end
            end
        end
    endtask

    // Task to test terminal count reached
    task test_terminal_count_reached();
        // Prepare for a new transfer
        TD = 9'b101010101; // Example data
        DAV = 1; // Indicate data is available
        #(CLK_PERIOD) DAV = 0; // Clear DAV

        // Assert load signal
        @(posedge Clk);
        // Wait for clock cycles to reach terminal count
        repeat (8) @(posedge Clk);
        
        if (!dut.TC_BitCnt) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] Terminal count was not reached."); end
        end
    endtask

endmodule

// ===== Requirement Group: REQ_FRAME_COMPLETION =====
module tb_REQ_FRAME_COMPLETION;
    reg __req_done = 1'b0;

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
        #(CLK_PERIOD) Rst = 1; // Hold reset for one clock cycle
        #(CLK_PERIOD); // Wait for a clock cycle to stabilize

        // Test scenarios
        frame_complete_with_data();
        frame_complete_no_data();
        ss_deasserted();

        // End simulation
        $display("PASS: [REQ_FRAME_COMPLETION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task for frame completion with data
    task frame_complete_with_data();
        // Prepare data for transmission
        TD = 9'b101010101; // Example data
        DAV = 1; // Indicate data is available
        #(CLK_PERIOD); // Wait for a clock cycle

        // Assert load signal
        #(CLK_PERIOD);
        DAV = 0; // Clear DAV after loading

        // Wait for frame completion
        wait(FRE == 1);
        // Check FRE is asserted
        if (FRE !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FRE not asserted after data transmission."); end
        end

        // Check SS is deasserted
        if (SS !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] SS not deasserted after data transmission."); end
        end

        // Simulate a response from the slave
        MISO = 8'b01010101; // Example received data
        #(CLK_PERIOD); // Wait for a clock cycle

        // Check if FWE is asserted
        if (FWE !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FWE not asserted after data reception."); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FRE not asserted after data transmission with no data."); end
        end

        // Check SS is deasserted
        if (SS !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] SS not deasserted after data transmission with no data."); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FRE not asserted after data transmission."); end
        end

        // Check SS is deasserted
        if (SS !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] SS not deasserted after data transmission."); end
        end
    endtask

endmodule

// ===== Requirement Group: REQ_FIFO_WRITE_ENABLE =====
module tb_REQ_FIFO_WRITE_ENABLE;
    reg __req_done = 1'b0;

    // Parameters
    localparam CLK_PERIOD = 10; // Clock period in time units

    // DUT Signals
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
        LSB = 0; // MSB first
        Mode = 2'b00; // SPI mode 0
        Rate = 3'b000; // Default rate
        DAV = 0;
        TD = 9'b0;
        MISO = 1'b0;

        // Reset DUT
        #(CLK_PERIOD) Rst = 0; // Release reset
        #(CLK_PERIOD) Rst = 1; // Assert reset again to initialize

        // Test case 1: FIFO write ready
        test_fifo_write_ready();

        // Test case 2: FIFO write not ready
        test_fifo_write_not_ready();

        // End simulation
        $display("PASS: [REQ_FIFO_WRITE_ENABLE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to test FIFO write ready condition
    task test_fifo_write_ready;
        begin
            // Prepare data for transmission
            TD = 9'b101010101; // Example data
            DAV = 1; // Indicate data is available
            #(CLK_PERIOD); // Wait for a clock cycle

            // Assert that FWE is not set yet
            if (FWE !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE should not be asserted before RdEn and TC_BitCnt."); end
            end

            // Simulate RdEn being set and TC_BitCnt being reached
            @(posedge Clk);
            // Simulate the conditions for FWE to be asserted
            // Assuming the DUT logic will handle this
            @(posedge Clk);
            // Wait for the terminal count to be reached
            wait(dut.BitCnt == 8); // Assuming BitCnt is a signal in the DUT that counts bits

            // Check if FWE is asserted
            if (FWE !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE should be asserted when RdEn is set and TC_BitCnt is reached."); end
            end

            // Reset signals for next test
            DAV = 0;
            #(CLK_PERIOD);
        end
    endtask

    // Task to test FIFO write not ready condition
    task test_fifo_write_not_ready;
        begin
            // Prepare data for transmission
            TD = 9'b110011001; // Example data
            DAV = 1; // Indicate data is available
            #(CLK_PERIOD); // Wait for a clock cycle

            // Assert that FWE is not set yet
            if (FWE !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE should not be asserted before RdEn and TC_BitCnt."); end
            end

            // Simulate RdEn being set but not reaching TC_BitCnt
            @(posedge Clk);
            // Simulate RdEn being set
            // This would typically be done by the DUT logic
            // Check if FWE remains deasserted
            if (FWE !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE should not be asserted if TC_BitCnt is not reached."); end
            end

            // Reset signals for next test
            DAV = 0;
            #(CLK_PERIOD);
        end
    endtask

endmodule

// ===== Combined Top-Level Runner =====
module spixif_combined_tb;
    tb_REQ_RESET_INIT u_REQ_RESET_INIT();
    tb_REQ_LOAD_AND_START u_REQ_LOAD_AND_START();
    tb_REQ_SCK_GENERATION u_REQ_SCK_GENERATION();
    tb_REQ_DATA_SHIFT_OUT u_REQ_DATA_SHIFT_OUT();
    tb_REQ_DATA_SHIFT_IN u_REQ_DATA_SHIFT_IN();
    tb_REQ_BIT_COUNTING u_REQ_BIT_COUNTING();
    tb_REQ_FRAME_COMPLETION u_REQ_FRAME_COMPLETION();
    tb_REQ_FIFO_WRITE_ENABLE u_REQ_FIFO_WRITE_ENABLE();

    initial begin
        wait (u_REQ_RESET_INIT.__req_done && u_REQ_LOAD_AND_START.__req_done && u_REQ_SCK_GENERATION.__req_done && u_REQ_DATA_SHIFT_OUT.__req_done && u_REQ_DATA_SHIFT_IN.__req_done && u_REQ_BIT_COUNTING.__req_done && u_REQ_FRAME_COMPLETION.__req_done && u_REQ_FIFO_WRITE_ENABLE.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
