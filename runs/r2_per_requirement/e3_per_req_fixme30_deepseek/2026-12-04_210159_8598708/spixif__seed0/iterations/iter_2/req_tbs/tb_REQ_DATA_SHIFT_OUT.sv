`timescale 1ns/1ps

module tb_REQ_DATA_SHIFT_OUT;
    // DUT signals
    reg Rst, Clk, LSB, DAV;
    reg [1:0] Mode;
    reg [2:0] Rate;
    reg [8:0] TD;
    reg MISO;
    wire FRE, FWE, SS, SCK, MOSI;
    wire [7:0] RD;
    
    // Testbench control
    integer test_count = 0;
    reg [8:0] test_td;
    reg test_lsb;
    
    // Clock generation
    initial Clk = 0;
    always #5 Clk = ~Clk;
    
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
    
    // Task to reset DUT
    task reset_dut;
        begin
            Rst = 1;
            DAV = 0;
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b111;  // Fastest rate
            TD = 9'h000;
            MISO = 0;
            @(posedge Clk);
            #1;
            Rst = 0;
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to start transmission
    task start_transfer;
        input [8:0] data;
        input lsb_first;
        input [1:0] spi_mode;
        input [2:0] spi_rate;
        begin
            LSB = lsb_first;
            Mode = spi_mode;
            Rate = spi_rate;
            TD = data;
            DAV = 1;
            @(posedge Clk);
            #1;
            DAV = 0;
        end
    endtask
    
    // Task to check MOSI during transmission
    task check_mosi_shift;
        input [8:0] data;
        input lsb_first;
        input [1:0] spi_mode;
        input [2:0] spi_rate;
        integer i;
        reg [8:0] osr_expected;
        reg mosi_expected;
        integer timeout_count;
        reg prev_sck;
        begin
            // Initialize expected OSR
            osr_expected = data;
            
            // Wait for SS to go low (start of transfer)
            timeout_count = 0;
            while (SS !== 0) begin
                @(posedge Clk);
                timeout_count++;
                if (timeout_count > 1000) begin
                    $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] SS never asserted");
                end
            end
            
            // Wait for first SCK rising edge (shift event)
            timeout_count = 0;
            while (SCK !== 1'b1) begin
                @(posedge Clk);
                timeout_count++;
                if (timeout_count > 1000) begin
                    $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] SCK never goes high");
                end
            end
            #1;
            
            // Check each bit
            for (i = 0; i < 9; i++) begin
                // Determine expected MOSI based on direction
                if (lsb_first)
                    mosi_expected = osr_expected[0];
                else
                    mosi_expected = osr_expected[8];
                
                // Sample MOSI after shift event
                #1;
                if (MOSI !== mosi_expected) begin
                    $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] MOSI mismatch at bit %0d: expected %b, got %b", i, mosi_expected, MOSI);
                end
                
                // Update expected OSR after shift
                if (lsb_first)
                    osr_expected = osr_expected >> 1;
                else
                    osr_expected = osr_expected << 1;
                
                // Wait for next SCK rising edge (next shift event)
                if (i < 8) begin
                    timeout_count = 0;
                    prev_sck = SCK;
                    while (SCK !== 1'b1 || prev_sck === 1'b1) begin
                        prev_sck = SCK;
                        @(posedge Clk);
                        timeout_count++;
                        if (timeout_count > 1000) begin
                            $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] SCK never goes high at bit %0d", i+1);
                        end
                    end
                    #1;
                end
            end
            
            // Wait for transfer to complete
            timeout_count = 0;
            while (FWE !== 1) begin
                @(posedge Clk);
                timeout_count++;
                if (timeout_count > 1000) begin
                    $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] FWE never asserted");
                end
            end
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Test 1: LSB-first shift
    task test_lsb_first_shift;
        begin
            $display("Testing LSB-first shift...");
            reset_dut();
            test_td = 9'b101100101;
            test_lsb = 1;
            start_transfer(test_td, test_lsb, 2'b00, 3'b111);
            check_mosi_shift(test_td, test_lsb, 2'b00, 3'b111);
            test_count++;
        end
    endtask
    
    // Test 2: MSB-first shift
    task test_msb_first_shift;
        begin
            $display("Testing MSB-first shift...");
            reset_dut();
            test_td = 9'b101100101;
            test_lsb = 0;
            start_transfer(test_td, test_lsb, 2'b00, 3'b111);
            check_mosi_shift(test_td, test_lsb, 2'b00, 3'b111);
            test_count++;
        end
    endtask
    
    // Test 3: MOSI LSB output specific pattern
    task test_mosi_lsb_output;
        begin
            $display("Testing MOSI LSB output...");
            reset_dut();
            test_td = 9'b000000001; // LSB = 1
            test_lsb = 1;
            start_transfer(test_td, test_lsb, 2'b00, 3'b111);
            check_mosi_shift(test_td, test_lsb, 2'b00, 3'b111);
            test_count++;
        end
    endtask
    
    // Test 4: MOSI MSB output specific pattern
    task test_mosi_msb_output;
        begin
            $display("Testing MOSI MSB output...");
            reset_dut();
            test_td = 9'b100000000; // MSB = 1
            test_lsb = 0;
            start_transfer(test_td, test_lsb, 2'b00, 3'b111);
            check_mosi_shift(test_td, test_lsb, 2'b00, 3'b111);
            test_count++;
        end
    endtask
    
    // Test 5: MOSI LSB zero
    task test_mosi_lsb_zero;
        begin
            $display("Testing MOSI LSB zero...");
            reset_dut();
            test_td = 9'b111111110; // LSB = 0
            test_lsb = 1;
            start_transfer(test_td, test_lsb, 2'b00, 3'b111);
            check_mosi_shift(test_td, test_lsb, 2'b00, 3'b111);
            test_count++;
        end
    endtask
    
    // Test 6: MOSI MSB zero
    task test_mosi_msb_zero;
        begin
            $display("Testing MOSI MSB zero...");
            reset_dut();
            test_td = 9'b011111111; // MSB = 0
            test_lsb = 0;
            start_transfer(test_td, test_lsb, 2'b00, 3'b111);
            check_mosi_shift(test_td, test_lsb, 2'b00, 3'b111);
            test_count++;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        Rst = 0;
        DAV = 0;
        LSB = 0;
        Mode = 2'b00;
        Rate = 3'b111;
        TD = 9'h000;
        MISO = 0;
        
        // Run all tests
        test_lsb_first_shift();
        test_msb_first_shift();
        test_mosi_lsb_output();
        test_mosi_msb_output();
        test_mosi_lsb_zero();
        test_mosi_msb_zero();
        
        // All tests passed
        $display("PASS: [REQ_DATA_SHIFT_OUT]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] Testbench timeout");
    end

endmodule
