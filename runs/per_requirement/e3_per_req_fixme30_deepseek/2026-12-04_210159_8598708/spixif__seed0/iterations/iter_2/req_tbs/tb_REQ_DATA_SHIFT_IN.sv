module tb_REQ_DATA_SHIFT_IN;
    // DUT signals
    reg Rst, Clk, LSB, DAV, MISO;
    reg [1:0] Mode;
    reg [2:0] Rate;
    reg [8:0] TD;
    wire FRE, FWE, SS, SCK, MOSI;
    wire [7:0] RD;
    
    // Testbench control
    integer test_count = 0;
    reg [7:0] expected_rd;
    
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
    
    // Clock generation
    initial Clk = 0;
    always #5 Clk = ~Clk;
    
    // Task to reset DUT
    task reset_dut;
        begin
            Rst = 1;
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b000;
            DAV = 0;
            TD = 9'b0;
            MISO = 0;
            @(posedge Clk);
            #1;
            Rst = 0;
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to wait for FWE assertion with timeout
    task wait_for_fwe;
        begin
            integer wait_count;
            wait_count = 0;
            while (FWE !== 1'b1) begin
                @(posedge Clk);
                wait_count = wait_count + 1;
                if (wait_count > 1000) begin
                    $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] FWE never asserted");
                end
            end
            #1;
        end
    endtask
    
    // Task to perform a full SPI transaction with MISO pattern
    // LSB_first: 1 for LSB-first, 0 for MSB-first
    // miso_pattern: 8-bit pattern to drive on MISO during transaction
    task spi_transaction;
        input LSB_first;
        input [7:0] miso_pattern;
        begin
            integer i;
            integer wait_count;
            reg [7:0] expected_pattern;
            
            // Configure
            LSB = LSB_first;
            Mode = 2'b00; // CPOL=0, CPHA=0
            Rate = 3'b000; // fastest rate
            DAV = 0;
            TD = 9'b0;
            
            // Start transaction
            @(posedge Clk);
            #1;
            DAV = 1;
            TD = 9'b0; // don't care for shift-in test
            @(posedge Clk);
            #1;
            DAV = 0;
            
            // Wait for SS to go low (transaction start) with timeout
            wait_count = 0;
            while (SS !== 1'b0) begin
                @(posedge Clk);
                wait_count = wait_count + 1;
                if (wait_count > 100) begin
                    $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] SS never asserted low");
                end
            end
            #1;
            
            // Drive MISO bits according to direction
            // For CPHA=0, data is sampled on rising edge of SCK
            // Drive MISO on falling edge of SCK (or before rising edge)
            // Use Clk edges to synchronize with SCK generation
            for (i = 0; i < 8; i = i + 1) begin
                // Wait for a falling edge of SCK (or low phase)
                // Since SCK toggles fast, use Clk-based synchronization
                // Drive MISO at a safe point before the sampling edge
                
                // Wait for SCK to be low (start of bit period)
                wait_count = 0;
                while (SCK !== 1'b0) begin
                    @(posedge Clk);
                    #1;
                    wait_count = wait_count + 1;
                    if (wait_count > 200) begin
                        $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] SCK never went low");
                    end
                end
                #1;
                
                // Set MISO for this bit
                if (LSB_first)
                    MISO = miso_pattern[i];
                else
                    MISO = miso_pattern[7-i];
                
                // Wait for rising edge (sampling edge)
                // Use a fixed delay based on Clk to ensure we catch the edge
                wait_count = 0;
                while (SCK !== 1'b1) begin
                    @(posedge Clk);
                    #1;
                    wait_count = wait_count + 1;
                    if (wait_count > 200) begin
                        $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] SCK never went high");
                    end
                end
                #1;
            end
            
            // Wait for transaction completion
            wait_for_fwe;
            
            // Capture expected value
            expected_pattern = miso_pattern;
            
            // Check RD
            if (RD !== expected_pattern) begin
                $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] RD mismatch: expected %02h, got %02h", expected_pattern, RD);
            end
            
            // Wait for SS to go high with timeout
            wait_count = 0;
            while (SS !== 1'b1) begin
                @(posedge Clk);
                wait_count = wait_count + 1;
                if (wait_count > 100) begin
                    $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] SS never went high");
                end
            end
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Test 1: LSB-first capture with alternating pattern
    task test_lsb_first_capture;
        begin
            $display("Testing LSB-first capture...");
            reset_dut;
            spi_transaction(1, 8'b10101010);
            test_count = test_count + 1;
        end
    endtask
    
    // Test 2: MSB-first capture with alternating pattern
    task test_msb_first_capture;
        begin
            $display("Testing MSB-first capture...");
            reset_dut;
            spi_transaction(0, 8'b10101010);
            test_count = test_count + 1;
        end
    endtask
    
    // Test 3: MISO captured high (all ones)
    task test_miso_captured_high;
        begin
            $display("Testing MISO captured high...");
            reset_dut;
            spi_transaction(1, 8'b11111111);
            test_count = test_count + 1;
        end
    endtask
    
    // Test 4: MISO captured low (all zeros)
    task test_miso_captured_low;
        begin
            $display("Testing MISO captured low...");
            reset_dut;
            spi_transaction(0, 8'b00000000);
            test_count = test_count + 1;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        Rst = 0;
        LSB = 0;
        Mode = 2'b00;
        Rate = 3'b000;
        DAV = 0;
        TD = 9'b0;
        MISO = 0;
        
        // Run tests
        test_lsb_first_capture;
        test_msb_first_capture;
        test_miso_captured_high;
        test_miso_captured_low;
        
        // All tests passed
        $display("PASS: [REQ_DATA_SHIFT_IN]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #200000;
        $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] Testbench timeout");
    end

endmodule
