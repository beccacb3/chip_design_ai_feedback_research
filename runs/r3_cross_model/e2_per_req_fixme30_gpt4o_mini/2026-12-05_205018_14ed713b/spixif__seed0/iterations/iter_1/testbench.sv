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
        #(CLK_PERIOD);
        Rst = 0;
        #(CLK_PERIOD); // Allow time for DUT to stabilize

        // Check internal states after reset
        check_initial_conditions();

        // End simulation
        $display("PASS: [REQ_RESET_INIT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to check initial conditions
    task check_initial_conditions;
        // Check FRE
        if (FRE !== 1'b0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] FRE should be 0 after reset"); end

        // Check FWE
        if (FWE !== 1'b0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] FWE should be 0 after reset"); end

        // Check SS
        #(CLK_PERIOD); // Allow time for SS to stabilize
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
        .FRE(FRE),
        .TD(TD),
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
        MISO = 0;

        // Reset DUT
        #(CLK_PERIOD) Rst = 0; // Release reset
        #(CLK_PERIOD) Rst = 1; // Assert reset again to ensure initialization

        // Test scenarios
        test_new_data_available();
        test_load_with_read_bit();
        test_load_with_write_bit();
        test_idle_without_data();

        // End of tests
        $display("PASS: [REQ_LOAD_AND_START]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to test new data available
    task test_new_data_available();
        // Prepare data
        TD = 9'b101010101; // Example data
        DAV = 1; // Assert DAV
        #(CLK_PERIOD); // Wait for one clock cycle

        // Check if SS is asserted low
        if (SS !== 0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] SS should be low when DAV is high."); end

        // Check if FRE is asserted
        if (FRE !== 1) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] FRE should be asserted when data is loaded."); end

        // Check if FWE is not asserted
        if (FWE !== 0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] FWE should not be asserted yet."); end

        // Reset for next test
        DAV = 0;
        #(CLK_PERIOD);
    endtask

    // Task to test load with read bit
    task test_load_with_read_bit();
        // Prepare data with read bit
        TD = 9'b101010110; // Last bit indicates read operation
        DAV = 1; // Assert DAV
        #(CLK_PERIOD); // Wait for one clock cycle

        // Check if SS is asserted low
        if (SS !== 0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] SS should be low when DAV is high."); end

        // Check if FRE is asserted
        if (FRE !== 1) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] FRE should be asserted when data is loaded."); end

        // Check if FWE is not asserted
        if (FWE !== 0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] FWE should not be asserted yet."); end

        // Reset for next test
        DAV = 0;
        #(CLK_PERIOD);
    endtask

    // Task to test load with write bit
    task test_load_with_write_bit();
        // Prepare data with write bit
        TD = 9'b101010100; // Last bit indicates write operation
        DAV = 1; // Assert DAV
        #(CLK_PERIOD); // Wait for one clock cycle

        // Check if SS is asserted low
        if (SS !== 0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] SS should be low when DAV is high."); end

        // Check if FRE is asserted
        if (FRE !== 1) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] FRE should be asserted when data is loaded."); end

        // Check if FWE is not asserted
        if (FWE !== 0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] FWE should not be asserted yet."); end

        // Reset for next test
        DAV = 0;
        #(CLK_PERIOD);
    endtask

    // Task to test idle without data
    task test_idle_without_data();
        // Ensure DAV is low
        DAV = 0;
        #(CLK_PERIOD); // Wait for one clock cycle

        // Check if SS remains high
        if (SS !== 1) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] SS should be high when DAV is low."); end

        // Check if FRE is not asserted
        if (FRE !== 0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] FRE should not be asserted when idle."); end

        // Check if FWE is not asserted
        if (FWE !== 0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] FWE should not be asserted when idle."); end
    endtask

endmodule

// ===== Requirement Group: REQ_CLOCK_DIVIDER =====
module tb_REQ_CLOCK_DIVIDER;
    reg __req_done = 1'b0;

    // Parameters
    localparam CLK_PERIOD = 10; // Clock period in time units
    localparam MAX_RATE = 3'b111; // Maximum rate value (3 bits)
    localparam MIN_RATE = 3'b000; // Minimum rate value (0)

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
        Mode = 2'b00;
        Rate = MIN_RATE;
        DAV = 0;
        TD = 9'b0;
        MISO = 0;

        // Apply reset
        #(CLK_PERIOD);
        Rst = 0;
        #(CLK_PERIOD);

        // Test scenarios
        rate_zero_reload();
        rate_max_reload();
        counter_decrementing();
        counter_reached_zero();

        // End of test
        $display("PASS: [REQ_CLOCK_DIVIDER]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task for testing rate zero reload
    task rate_zero_reload;
        begin
            Rate = MIN_RATE; // Set rate to zero
            #(CLK_PERIOD);
            // Check if CE_Cntr is not loaded
            if (dut.CE_Cntr != 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] rate_zero_reload: CE_Cntr should not be loaded."); end
            end
        end
    endtask

    // Task for testing rate max reload
    task rate_max_reload;
        begin
            Rate = MAX_RATE; // Set rate to maximum
            #(CLK_PERIOD);
            // Check if CE_Cntr is loaded correctly
            if (dut.CE_Cntr != 7) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] rate_max_reload: CE_Cntr should be loaded with 7."); end
            end
        end
    endtask

    // Task for testing counter decrementing
    task counter_decrementing;
        begin
            Rate = 3'b001; // Set rate to 1
            #(CLK_PERIOD);
            dut.Ld = 1; // Load the counter
            #(CLK_PERIOD);
            dut.Ld = 0; // Release load
            // Wait for a few clock cycles to allow decrementing
            repeat (5) @(posedge Clk);
            // Check if CE_Cntr is decremented
            if (dut.CE_Cntr != 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] counter_decrementing: CE_Cntr should have decremented."); end
            end
        end
    endtask

    // Task for testing counter reached zero
    task counter_reached_zero;
        begin
            Rate = 3'b001; // Set rate to 1
            #(CLK_PERIOD);
            dut.Ld = 1; // Load the counter
            #(CLK_PERIOD);
            dut.Ld = 0; // Release load
            // Wait for the counter to reach zero
            repeat (3) @(posedge Clk); // Increased wait time
            // Check if FRE is asserted
            if (!dut.FRE) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] counter_reached_zero: FRE should be asserted when counter reaches zero."); end
            end
        end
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

        // Allow some time for DUT to stabilize after reset
        #(CLK_PERIOD);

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
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Check SCK idle level
    task check_sck_idle_level();
        // Wait for reset to deassert
        @(negedge Rst);
        #1; // Wait for a delta cycle
        if (SCK !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCK_GENERATION] SCK should be idle low after reset."); end
        end
    endtask

    // Check SCK inverted idle
    task check_sck_inverted_idle();
        // Set Mode to inverted clock
        Mode = 2'b01; // Example mode that inverts clock
        #1; // Wait for a delta cycle
        // Allow time for DUT to respond
        #(CLK_PERIOD);
        if (SCK !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCK_GENERATION] SCK should be idle high in inverted mode."); end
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
        #(CLK_PERIOD);
        // Wait for a few clock cycles to observe toggling
        repeat (5) @(posedge Clk);
        if (SCK === 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCK_GENERATION] SCK should toggle high during transmission."); end
        end
        repeat (5) @(posedge Clk);
        if (SCK === 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCK_GENERATION] SCK should toggle low during transmission."); end
        end
    endtask

    // Check OSR clock active
    task check_osr_clock_active();
        // Set DAV to indicate data is available
        DAV = 1;
        #1; // Wait for a delta cycle
        // Allow time for DUT to respond
        #(CLK_PERIOD);
        // Check if the output shift register clock is active
        if (SCK === 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCK_GENERATION] OSR clock should be active when DAV is high."); end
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
        MISO = 8'b0;

        // Reset DUT
        #(CLK_PERIOD) Rst = 0; // Release reset
        #(CLK_PERIOD) Rst = 1; // Assert reset again

        // Test Case 1: Bit Counter Reset
        Ld_and_check(1);
        #(CLK_PERIOD);
        if (dut.BitCnt !== 7) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] bit_counter_reset failed"); end
        end

        // Test Case 2: Bit Counter Decrement
        Ld_and_check(1);
        #(CLK_PERIOD); // Allow time for loading
        for (int i = 0; i < 7; i++) begin
            #(CLK_PERIOD); // Wait for clock edge
            if (dut.BitCnt !== 6 - i) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] bit_counter_decrement failed at count %0d", 6 - i); end
            end
        end

        // Test Case 3: Terminal Count Reached
        Ld_and_check(1);
        #(CLK_PERIOD); // Allow time for loading
        for (int i = 0; i < 7; i++) begin
            #(CLK_PERIOD); // Wait for clock edge
        end
        if (dut.TC_BitCnt !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] terminal_count_reached failed"); end
        end

        // End of tests
        $display("PASS: [REQ_BIT_COUNTING]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to load data and check the bit counter
    task Ld_and_check(input bit load);
        begin
            if (load) begin
                DAV = 1;
                TD = 9'b101010101; // Example data
                #(CLK_PERIOD); // Allow time for DUT to process DAV
                DAV = 0;
            end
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
        begin __req_done = 1'b1; wait (!__req_done); end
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
        if (FRE !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Frame not completed with data."); end
        end

        // Check SS is deasserted
        if (SS !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] SS not deasserted after frame completion."); end
        end

        // Reset signals for next test
        DAV = 0;
        #(CLK_PERIOD);
    endtask

    // Task to test frame completion with no data
    task test_frame_complete_no_data();
        reset_dut(); // Reset before test
        DAV = 0; // No data available
        #(CLK_PERIOD); // Wait for one clock cycle

        // Wait for frame completion
        wait(FRE == 1);
        if (FRE !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Frame not completed with no data."); end
        end

        // Check SS is deasserted
        if (SS !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] SS not deasserted after frame completion."); end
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
        if (FRE !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Frame not completed with data."); end
        end

        // Check SS is deasserted
        if (SS !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] SS not deasserted after frame completion."); end
        end

        // Reset signals for next test
        DAV = 0;
        #(CLK_PERIOD);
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
        LSB = 0;
        Mode = 2'b00;
        Rate = 3'b000;
        DAV = 0;
        TD = 9'b0;
        MISO = 8'b0;

        // Reset DUT
        #(CLK_PERIOD) Rst = 0; // Release reset
        #(CLK_PERIOD) Rst = 1; // Assert reset again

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
            #(CLK_PERIOD); // Wait for one clock cycle

            // Assert that FWE is not set yet
            if (FWE !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE should not be asserted before TC_BitCnt."); end
            end

            // Simulate the condition for terminal count
            @(posedge Clk);
            // Wait for the next clock cycle to allow DUT to process
            @(posedge Clk);
            // Check if FWE is asserted after TC_BitCnt
            if (FWE !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE should be asserted after TC_BitCnt."); end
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
            #(CLK_PERIOD); // Wait for one clock cycle

            // Simulate the condition where TC_BitCnt is not reached
            @(posedge Clk);
            // Check if FWE is not asserted
            if (FWE !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE should not be asserted when TC_BitCnt is not reached."); end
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
    tb_REQ_CLOCK_DIVIDER u_REQ_CLOCK_DIVIDER();
    tb_REQ_SCK_GENERATION u_REQ_SCK_GENERATION();
    tb_REQ_BIT_COUNTING u_REQ_BIT_COUNTING();
    tb_REQ_FRAME_COMPLETION u_REQ_FRAME_COMPLETION();
    tb_REQ_FIFO_WRITE_ENABLE u_REQ_FIFO_WRITE_ENABLE();

    initial begin
        wait (u_REQ_RESET_INIT.__req_done && u_REQ_LOAD_AND_START.__req_done && u_REQ_CLOCK_DIVIDER.__req_done && u_REQ_SCK_GENERATION.__req_done && u_REQ_BIT_COUNTING.__req_done && u_REQ_FRAME_COMPLETION.__req_done && u_REQ_FIFO_WRITE_ENABLE.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
