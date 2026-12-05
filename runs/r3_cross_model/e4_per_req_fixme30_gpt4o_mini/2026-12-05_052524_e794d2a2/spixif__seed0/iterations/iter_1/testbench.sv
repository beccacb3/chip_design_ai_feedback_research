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

    // Reset and check initialization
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
        #(CLK_PERIOD); // Wait for one clock cycle
        Rst = 0;
        #(CLK_PERIOD * 2); // Wait for two clock cycles for stabilization

        // Check initial states
        check_initial_states();

        // End simulation
        $display("PASS: [REQ_RESET_INIT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to check initial states
    task check_initial_states;
        // Check FRE
        if (FRE !== 1'b0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] FRE should be 0 after reset"); end

        // Check FWE
        if (FWE !== 1'b0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] FWE should be 0 after reset"); end

        // Check SS
        if (SS !== 1'b1) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] SS should be 1 after reset"); end

        // Check SCK
        if (SCK !== 1'b0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] SCK should be 0 after reset"); end

        // Check MOSI
        if (MOSI !== 1'b0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] MOSI should be 0 after reset"); end

        // Check RD
        if (RD !== 8'b0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] RD should be 0 after reset"); end

        // Check LSB
        if (LSB !== 1'b0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] LSB should be 0 after reset"); end

        // Check Mode
        if (Mode !== 2'b00) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] Mode should be 00 after reset"); end

        // Check Rate
        if (Rate !== 3'b000) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] Rate should be 000 after reset"); end

        // Check DAV
        if (DAV !== 1'b0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] DAV should be 0 after reset"); end

        // Check TD
        if (TD !== 9'b0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] TD should be 0 after reset"); end
    endtask

endmodule

// ===== Requirement Group: REQ_LOAD_AND_START =====
module tb_REQ_LOAD_AND_START;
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

    // Test: new_data_available
    task test_new_data_available();
        // Prepare data
        TD = 9'b101010101; // Example data
        DAV = 1; // Assert DAV
        #(CLK_PERIOD); // Wait for one clock cycle

        // Check if SS is low and FRE is asserted
        if (SS !== 0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] SS should be low when DAV is high."); end
        
        // Wait for DUT to process DAV
        #(CLK_PERIOD); 

        if (FRE !== 1) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] FRE should be asserted when data is loaded."); end

        // Reset for next test
        DAV = 0;
        #(CLK_PERIOD);
    endtask

    // Test: load_with_read_bit
    task test_load_with_read_bit();
        // Prepare data with read bit
        TD = 9'b101010101; // Example data with read bit
        DAV = 1; // Assert DAV
        #(CLK_PERIOD); // Wait for one clock cycle

        // Wait for DUT to process DAV
        #(CLK_PERIOD); 

        // Check if FRE is asserted and the read bit is captured
        if (FRE !== 1) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] FRE should be asserted after loading data."); end
        if (RD !== TD[7:0]) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] RD should match TD[7:0] after loading."); end

        // Reset for next test
        DAV = 0;
        #(CLK_PERIOD);
    endtask

    // Test: load_with_write_bit
    task test_load_with_write_bit();
        // Prepare data with write bit
        TD = 9'b001010101; // Example data with write bit
        DAV = 1; // Assert DAV
        #(CLK_PERIOD); // Wait for one clock cycle

        // Wait for DUT to process DAV
        #(CLK_PERIOD); 

        // Check if FRE is asserted and the write bit is captured
        if (FRE !== 1) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] FRE should be asserted after loading data."); end
        if (RD !== TD[7:0]) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] RD should match TD[7:0] after loading."); end

        // Reset for next test
        DAV = 0;
        #(CLK_PERIOD);
    endtask

    // Test: idle_without_data
    task test_idle_without_data();
        // Ensure DAV is low
        DAV = 0;
        #(CLK_PERIOD); // Wait for one clock cycle

        // Check if SS remains high and FRE is not asserted
        if (SS !== 1) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] SS should be high when no data is available."); end
        if (FRE !== 0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] FRE should not be asserted when no data is available."); end
    endtask

endmodule

// ===== Requirement Group: REQ_SCK_GENERATION =====
module tb_REQ_SCK_GENERATION;
    reg __req_done = 1'b0;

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
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to check SCK idle level
    task check_sck_idle_level();
        // Wait for reset to deassert
        @(negedge Rst);
        #1; // Small delay to ensure SCK is stable
        if (SCK !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCK_GENERATION] SCK idle level is incorrect after reset."); end
        end
    endtask

    // Task to check SCK inverted idle level
    task check_sck_inverted_idle();
        // Set Mode to 2'b01 (inverted idle)
        Mode = 2'b01;
        #1; // Small delay to ensure SCK is stable
        if (SCK !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCK_GENERATION] SCK inverted idle level is incorrect."); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCK_GENERATION] SCK did not toggle as expected."); end
        end
    endtask

    // Task to check OSR clock active
    task check_osr_clock_active();
        // Set DAV high to trigger OSR clock
        DAV = 1;
        #1; // Small delay to ensure SCK is stable
        if (SCK !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCK_GENERATION] OSR clock is not active when DAV is high."); end
        end
        DAV = 0; // Reset DAV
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
        #(CLK_PERIOD); // Wait for one clock cycle
        DAV = 0; // Clear DAV after one clock

        // Wait for FRE to be asserted
        wait(FRE);
        // Check MOSI output
        check_mosi_output(1'b1, "LSB first shift failed on first bit");
        check_mosi_output(1'b0, "LSB first shift failed on second bit");
        check_mosi_output(1'b1, "LSB first shift failed on third bit");
        check_mosi_output(1'b0, "LSB first shift failed on fourth bit");
        check_mosi_output(1'b1, "LSB first shift failed on fifth bit");
        check_mosi_output(1'b0, "LSB first shift failed on sixth bit");
        check_mosi_output(1'b1, "LSB first shift failed on seventh bit");
        check_mosi_output(1'b0, "LSB first shift failed on eighth bit");
    endtask

    // Task for MSB first shift
    task msb_first_shift();
        LSB = 0; // Set MSB first
        TD = 9'b101010101; // Example data
        DAV = 1; // Indicate data is available
        #(CLK_PERIOD); // Wait for one clock cycle
        DAV = 0; // Clear DAV after one clock

        // Wait for FRE to be asserted
        wait(FRE);
        // Check MOSI output
        check_mosi_output(1'b1, "MSB first shift failed on first bit");
        check_mosi_output(1'b0, "MSB first shift failed on second bit");
        check_mosi_output(1'b1, "MSB first shift failed on third bit");
        check_mosi_output(1'b0, "MSB first shift failed on fourth bit");
        check_mosi_output(1'b1, "MSB first shift failed on fifth bit");
        check_mosi_output(1'b0, "MSB first shift failed on sixth bit");
        check_mosi_output(1'b1, "MSB first shift failed on seventh bit");
        check_mosi_output(1'b0, "MSB first shift failed on eighth bit");
    endtask

    // Task for MOSI LSB output
    task mosi_lsb_output();
        LSB = 1; // Set LSB first
        TD = 9'b000000001; // Example data
        DAV = 1; // Indicate data is available
        #(CLK_PERIOD); // Wait for one clock cycle
        DAV = 0; // Clear DAV after one clock

        // Wait for FRE to be asserted
        wait(FRE);
        // Check MOSI output
        if (MOSI !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] MOSI LSB output failed"); end
    endtask

    // Task for MOSI MSB output
    task mosi_msb_output();
        LSB = 0; // Set MSB first
        TD = 9'b100000000; // Example data
        DAV = 1; // Indicate data is available
        #(CLK_PERIOD); // Wait for one clock cycle
        DAV = 0; // Clear DAV after one clock

        // Wait for FRE to be asserted
        wait(FRE);
        // Check MOSI output
        if (MOSI !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] MOSI MSB output failed"); end
    endtask

    // Task for MOSI LSB zero
    task mosi_lsb_zero();
        LSB = 1; // Set LSB first
        TD = 9'b000000000; // Example data
        DAV = 1; // Indicate data is available
        #(CLK_PERIOD); // Wait for one clock cycle
        DAV = 0; // Clear DAV after one clock

        // Wait for FRE to be asserted
        wait(FRE);
        // Check MOSI output
        if (MOSI !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] MOSI LSB zero failed"); end
    endtask

    // Task for MOSI MSB zero
    task mosi_msb_zero();
        LSB = 0; // Set MSB first
        TD = 9'b000000000; // Example data
        DAV = 1; // Indicate data is available
        #(CLK_PERIOD); // Wait for one clock cycle
        DAV = 0; // Clear DAV after one clock

        // Wait for FRE to be asserted
        wait(FRE);
        // Check MOSI output
        if (MOSI !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] MOSI MSB zero failed"); end
    endtask

    // Task to check MOSI output
    task check_mosi_output(input logic expected_value, string message);
        #(CLK_PERIOD); // Wait for clock edge
        if (MOSI !== expected_value) begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] " + message); end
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
        #(CLK_PERIOD * 2) Rst = 1; // Assert reset again after two clock cycles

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
            LSB = 1; // Set LSB-first
            TD = 9'b101010101; // Example data to send
            DAV = 1; // Indicate data is available
            #(CLK_PERIOD); // Wait for one clock cycle
            DAV = 0; // Clear DAV

            // Simulate MISO data
            MISO = 8'b11001100; // Example data received
            #(CLK_PERIOD); // Wait for clock edge

            // Check received data
            if (RD !== 8'b11001100) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] LSB-first capture failed"); end
            end
        end
    endtask

    // Task for MSB-first capture
    task msb_first_capture;
        begin
            LSB = 0; // Set MSB-first
            TD = 9'b101010101; // Example data to send
            DAV = 1; // Indicate data is available
            #(CLK_PERIOD); // Wait for one clock cycle
            DAV = 0; // Clear DAV

            // Simulate MISO data
            MISO = 8'b11001100; // Example data received
            #(CLK_PERIOD); // Wait for clock edge

            // Check received data
            if (RD !== 8'b00110011) begin // Adjusted expected value for MSB-first
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] MSB-first capture failed"); end
            end
        end
    endtask

    // Task for MISO captured high
    task miso_captured_high;
        begin
            LSB = 1; // Set LSB-first
            TD = 9'b101010101; // Example data to send
            DAV = 1; // Indicate data is available
            #(CLK_PERIOD); // Wait for one clock cycle
            DAV = 0; // Clear DAV

            // Simulate MISO data
            MISO = 8'b11111111; // All bits high
            #(CLK_PERIOD); // Wait for clock edge

            // Check received data
            if (RD !== 8'b11111111) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] MISO captured high failed"); end
            end
        end
    endtask

    // Task for MISO captured low
    task miso_captured_low;
        begin
            LSB = 1; // Set LSB-first
            TD = 9'b101010101; // Example data to send
            DAV = 1; // Indicate data is available
            #(CLK_PERIOD); // Wait for one clock cycle
            DAV = 0; // Clear DAV

            // Simulate MISO data
            MISO = 8'b00000000; // All bits low
            #(CLK_PERIOD); // Wait for clock edge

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
        Mode = 2'b00;
        Rate = 3'b000;
        DAV = 0;
        TD = 9'b0;
        MISO = 1'b0;

        // Apply reset
        #(CLK_PERIOD);
        Rst = 0;
        #(CLK_PERIOD);

        // Test bit counter reset
        test_bit_counter_reset();

        // Test bit counter decrement
        test_bit_counter_decrement();

        // Test terminal count reached
        test_terminal_count_reached();

        // If all tests pass
        $display("PASS: [REQ_BIT_COUNTING]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to test bit counter reset
    task test_bit_counter_reset();
        // Start a new transfer
        DAV = 1;
        TD = 9'b101010101; // Example data
        #(CLK_PERIOD);
        DAV = 0;

        // Wait for the DUT to process
        #(CLK_PERIOD * 10); // Wait enough time for the transfer to complete

        // Check if the bit counter is reset to 7
        if (dut.BitCnt !== 7) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] Bit counter not reset to 7 after new transfer."); end
        end
    endtask

    // Task to test bit counter decrement
    task test_bit_counter_decrement();
        // Start a new transfer
        DAV = 1;
        TD = 9'b101010101; // Example data
        #(CLK_PERIOD);
        DAV = 0;

        // Wait for the DUT to process
        #(CLK_PERIOD * 10); // Wait enough time for the transfer to complete

        // Simulate CE_BitCnt events
        for (int i = 6; i >= 0; i--) begin
            #(CLK_PERIOD); // Wait for a clock cycle
            // Check if the bit counter decrements correctly
            if (dut.BitCnt !== i) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] Bit counter did not decrement correctly."); end
            end
        end
    endtask

    // Task to test terminal count reached
    task test_terminal_count_reached();
        // Start a new transfer
        DAV = 1;
        TD = 9'b101010101; // Example data
        #(CLK_PERIOD);
        DAV = 0;

        // Wait for the DUT to process
        #(CLK_PERIOD * 10); // Wait enough time for the transfer to complete

        // Check if terminal count is reached
        if (dut.TC_BitCnt !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] Terminal count not reached after transfer."); end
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
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to test frame completion with data
    task test_frame_complete_with_data();
        // Setup
        TD = 9'b101010101; // Example data
        DAV = 1; // Data available
        #(CLK_PERIOD); // Wait for a clock cycle

        // Assert load signal (simulate Ld_OSR)
        #(CLK_PERIOD); // Allow time for DUT to process
        if (!FRE) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Frame not completed with data."); end
        end

        // Check if SS is deasserted
        #(CLK_PERIOD); // Allow time for SS to settle
        if (SS !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] SS not deasserted after frame completion."); end
        end
    endtask

    // Task to test frame completion with no data
    task test_frame_complete_no_data();
        // Setup
        DAV = 0; // No data available
        #(CLK_PERIOD); // Wait for a clock cycle

        // Assert load signal (simulate Ld_OSR)
        #(CLK_PERIOD); // Allow time for DUT to process
        if (FRE) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Frame completed with no data."); end
        end

        // Check if SS is deasserted
        #(CLK_PERIOD); // Allow time for SS to settle
        if (SS !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] SS not deasserted after no data frame."); end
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
        if (!FRE) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Frame not completed with data."); end
        end

        // Check if SS is deasserted
        #(CLK_PERIOD); // Allow time for SS to settle
        if (SS !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] SS not deasserted after frame completion."); end
        end
    endtask

endmodule

// ===== Requirement Group: REQ_FIFO_WRITE_ENABLE =====
module tb_REQ_FIFO_WRITE_ENABLE;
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
        LSB = 0; // MSB first
        Mode = 2'b00; // SPI mode 0
        Rate = 3'b000; // Default rate
        DAV = 0;
        TD = 9'b0;
        MISO = 8'b0;

        // Release reset
        #(CLK_PERIOD) Rst = 0;
        #(CLK_PERIOD) Rst = 1;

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
            // Simulate conditions for FWE to be asserted
            // Assuming RdEn is set here
            // Wait for the next clock cycle to allow DUT to process
            @(posedge Clk);
            // Check if FWE is asserted
            if (FWE !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE should be asserted when RdEn is set and TC_BitCnt is reached."); end
            end

            // Reset conditions
            DAV = 0; // Clear data available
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

            // Simulate RdEn not being set
            @(posedge Clk);
            // Ensure FWE is not asserted
            if (FWE !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE should not be asserted when RdEn is not set."); end
            end

            // Reset conditions
            DAV = 0; // Clear data available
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
