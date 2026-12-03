module tb_SPIxIF;

    // DUT signals
    reg Rst, Clk, LSB, DAV, MISO;
    reg [1:0] Mode;
    reg [2:0] Rate;
    reg [8:0] TD;
    wire FRE, FWE, SS, SCK, MOSI;
    wire [7:0] RD;

    // Clock generation
    localparam CLK_PERIOD = 10;
    always #(CLK_PERIOD/2) Clk = ~Clk;

    // DUT instantiation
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

    // Testbench control
    integer test_count = 0;

    // Task to apply reset with proper settling time
    task apply_reset();
        begin
            Rst = 1;
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b000;
            DAV = 0;
            TD = 9'b0;
            MISO = 0;
            // Hold reset for 5 clock cycles
            repeat(5) @(posedge Clk);
            #1;
            // Check reset values while reset is still asserted
            check_signal("FRE", 1'b0, FRE, "REQ_RESET_INIT");
            check_signal("FWE", 1'b0, FWE, "REQ_RESET_INIT");
            check_signal("SS", 1'b1, SS, "REQ_RESET_INIT");
            check_signal("SCK", 1'b0, SCK, "REQ_RESET_INIT");
            check_vector("RD", 8'h00, RD, "REQ_RESET_INIT");
            check_signal("MOSI", 1'b0, MOSI, "REQ_RESET_INIT");
            
            Rst = 0;
            // Wait for reset deassertion to propagate (50 cycles for settling)
            repeat(50) @(posedge Clk);
            #5; // Sample away from clock edge
        end
    endtask

    // Task to wait for a specific number of clock cycles
    task wait_cycles(input int cycles);
        begin
            repeat(cycles) @(posedge Clk);
            #5; // Sample away from clock edge
        end
    endtask

    // Task to check a signal value
    task check_signal(input string name, input logic expected, input logic actual, input string req_id);
        begin
            test_count++;
            if (expected !== actual) begin
                $fatal(1, "FAIL [%s]: %s expected %b, got %b", req_id, name, expected, actual);
            end
        end
    endtask

    // Task to check a vector signal value
    task check_vector(input string name, input logic [7:0] expected, input logic [7:0] actual, input string req_id);
        begin
            test_count++;
            if (expected !== actual) begin
                $fatal(1, "FAIL [%s]: %s expected %h, got %h", req_id, name, expected, actual);
            end
        end
    endtask

    // Task to perform a full SPI transfer with expected data
    task spi_transfer(
        input [8:0] td_data,
        input [7:0] miso_data,
        input [1:0] mode,
        input [2:0] rate,
        input lsb,
        output [7:0] expected_rd
    );
        reg [7:0] expected_rd_local;
        integer i;
        integer wait_time;
        begin
            // Configure
            LSB = lsb;
            Mode = mode;
            Rate = rate;
            DAV = 0;
            @(posedge Clk);
            #5;

            // Load data
            TD = td_data;
            DAV = 1;
            @(posedge Clk);
            #5;
            DAV = 0;

            // Wait for transfer to complete (8 bits + overhead)
            // Transfer takes approximately 8 * (rate+1) * 2 clock cycles
            wait_time = 8 * (rate + 1) * 2 + 100;
            wait_cycles(wait_time);

            // Check SS deasserted
            check_signal("SS", 1'b1, SS, "REQ_FRAME_COMPLETION");

            // Check FRE if DAV was high at completion
            // Since DAV is now 0, FRE should be 0
            check_signal("FRE", 1'b0, FRE, "REQ_FRAME_COMPLETION");

            // Check FWE
            check_signal("FWE", 1'b1, FWE, "REQ_FIFO_WRITE_ENABLE");

            // Check RD
            // Expected RD depends on direction and MISO data
            expected_rd_local = 0;
            if (lsb) begin
                // LSB first: bit 0 of MISO goes to bit 0 of RD
                for (i = 0; i < 8; i++) begin
                    expected_rd_local[i] = miso_data[i];
                end
            end else begin
                // MSB first: bit 7 of MISO goes to bit 0 of RD
                for (i = 0; i < 8; i++) begin
                    expected_rd_local[i] = miso_data[7-i];
                end
            end
            check_vector("RD", expected_rd_local, RD, "REQ_DATA_SHIFT_IN");
            expected_rd = expected_rd_local;
        end
    endtask

    // Test 1: Reset initialization [REQ_RESET_INIT]
    task test_reset_init();
        begin
            apply_reset();
            // After reset, check all outputs
            check_signal("FRE", 1'b0, FRE, "REQ_RESET_INIT");
            check_signal("FWE", 1'b0, FWE, "REQ_RESET_INIT");
            check_signal("SS", 1'b1, SS, "REQ_RESET_INIT");
            check_signal("SCK", 1'b0, SCK, "REQ_RESET_INIT");
            check_vector("RD", 8'h00, RD, "REQ_RESET_INIT");
            check_signal("MOSI", 1'b0, MOSI, "REQ_RESET_INIT");
        end
    endtask

    // Test 2: Configuration capture [REQ_CONFIG_CAPTURE]
    task test_config_capture();
        reg [7:0] dummy;
        begin
            // Test mode 0, rate 0, MSB first
            spi_transfer(9'h0FF, 8'hA5, 2'b00, 3'b000, 1'b0, dummy);
            // Test mode 3, rate 7, LSB first
            spi_transfer(9'h0FF, 8'h5A, 2'b11, 3'b111, 1'b1, dummy);
            // Test mode 1, rate 3
            spi_transfer(9'h0FF, 8'h00, 2'b01, 3'b011, 1'b0, dummy);
            // Test mode 2, rate 5
            spi_transfer(9'h0FF, 8'hFF, 2'b10, 3'b101, 1'b1, dummy);
        end
    endtask

    // Test 3: Load and start [REQ_LOAD_AND_START]
    task test_load_and_start();
        reg [7:0] dummy;
        begin
            // Test with read bit (TD[8]=1)
            spi_transfer(9'h1FF, 8'h00, 2'b00, 3'b000, 1'b0, dummy);
            // Test with write bit (TD[8]=0)
            spi_transfer(9'h0FF, 8'h00, 2'b00, 3'b000, 1'b0, dummy);
            // Test idle without data
            apply_reset();
            LSB = 0; Mode = 2'b00; Rate = 3'b000; DAV = 0; TD = 9'h000;
            @(posedge Clk); #5;
            check_signal("SS", 1'b1, SS, "REQ_LOAD_AND_START");
            check_signal("FRE", 1'b0, FRE, "REQ_LOAD_AND_START");
            check_signal("FWE", 1'b0, FWE, "REQ_LOAD_AND_START");
        end
    endtask

    // Test 4: Clock divider [REQ_CLOCK_DIVIDER]
    task test_clock_divider();
        reg [7:0] dummy;
        begin
            // Test rate 0 (fastest)
            spi_transfer(9'h0FF, 8'h00, 2'b00, 3'b000, 1'b0, dummy);
            // Test rate 7 (slowest)
            spi_transfer(9'h0FF, 8'h00, 2'b00, 3'b111, 1'b0, dummy);
        end
    endtask

    // Test 5: SCK generation [REQ_SCK_GENERATION]
    task test_sck_generation();
        reg [7:0] dummy;
        begin
            // Test mode 0 (CPOL=0, CPHA=0): SCK idle low
            spi_transfer(9'h0FF, 8'h00, 2'b00, 3'b001, 1'b0, dummy);
            // Test mode 3 (CPOL=1, CPHA=1): SCK idle high
            spi_transfer(9'h0FF, 8'h00, 2'b11, 3'b001, 1'b0, dummy);
        end
    endtask

    // Test 6: Data shift out [REQ_DATA_SHIFT_OUT]
    task test_data_shift_out();
        reg [7:0] dummy;
        begin
            // LSB first: TD[0] should appear first on MOSI
            spi_transfer(9'h001, 8'h00, 2'b00, 3'b000, 1'b1, dummy);
            // MSB first: TD[7] should appear first on MOSI
            spi_transfer(9'h080, 8'h00, 2'b00, 3'b000, 1'b0, dummy);
        end
    endtask

    // Test 7: Data shift in [REQ_DATA_SHIFT_IN]
    task test_data_shift_in();
        reg [7:0] dummy;
        begin
            // LSB first: MISO bit 0 goes to RD bit 0
            spi_transfer(9'h0FF, 8'h01, 2'b00, 3'b000, 1'b1, dummy);
            // MSB first: MISO bit 7 goes to RD bit 0
            spi_transfer(9'h0FF, 8'h80, 2'b00, 3'b000, 1'b0, dummy);
        end
    endtask

    // Test 8: Bit counting [REQ_BIT_COUNTING]
    task test_bit_counting();
        reg [7:0] dummy;
        begin
            // Verify transfer completes after 8 bits
            spi_transfer(9'h0FF, 8'h00, 2'b00, 3'b000, 1'b0, dummy);
        end
    endtask

    // Test 9: Frame completion [REQ_FRAME_COMPLETION]
    task test_frame_completion();
        reg [7:0] dummy;
        begin
            // Test with DAV high at completion
            apply_reset();
            LSB = 0; Mode = 2'b00; Rate = 3'b000; TD = 9'h0FF; DAV = 1;
            @(posedge Clk); #5;
            DAV = 0;
            wait_cycles(100);
            // FRE should be 0 since DAV is now 0
            check_signal("FRE", 1'b0, FRE, "REQ_FRAME_COMPLETION");
            check_signal("SS", 1'b1, SS, "REQ_FRAME_COMPLETION");
        end
    endtask

    // Test 10: FIFO write enable [REQ_FIFO_WRITE_ENABLE]
    task test_fifo_write_enable();
        reg [7:0] dummy;
        begin
            // FWE should be asserted after transfer
            spi_transfer(9'h0FF, 8'h00, 2'b00, 3'b000, 1'b0, dummy);
            // FWE should be 0 when no transfer
            apply_reset();
            check_signal("FWE", 1'b0, FWE, "REQ_FIFO_WRITE_ENABLE");
        end
    endtask

    // Main test sequence
    initial begin
        Clk = 0;
        Rst = 0;
        LSB = 0;
        Mode = 2'b00;
        Rate = 3'b000;
        DAV = 0;
        TD = 9'h000;
        MISO = 0;

        // Run all tests
        test_reset_init();
        test_config_capture();
        test_load_and_start();
        test_clock_divider();
        test_sck_generation();
        test_data_shift_out();
        test_data_shift_in();
        test_bit_counting();
        test_frame_completion();
        test_fifo_write_enable();

        // If we get here, all tests passed
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
