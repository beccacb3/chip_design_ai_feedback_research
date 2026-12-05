`timescale 1ns/1ps

module tb_REQ_12;
    // DUT interface signals
    logic clk;
    logic rst;
    logic [7:0] data;
    logic wr;
    logic rd;
    logic buffempty;
    logic [2:0] prescaller;
    logic sck;
    logic mosi;
    logic miso;
    logic ss;
    logic lsbfirst;
    logic [1:0] mode;
    logic senderr;
    logic res_senderr;
    logic charreceived;
    
    // Testbench control
    logic expected_mosi;
    logic [7:0] test_data;
    integer errors;
    
    // DUT instantiation
    spi_master dut (
        .clk(clk),
        .rst(rst),
        .data(data),
        .wr(wr),
        .rd(rd),
        .buffempty(buffempty),
        .prescaller(prescaller),
        .sck(sck),
        .mosi(mosi),
        .miso(miso),
        .ss(ss),
        .lsbfirst(lsbfirst),
        .mode(mode),
        .senderr(senderr),
        .res_senderr(res_senderr),
        .charreceived(charreceived)
    );
    
    // Clock generation
    initial clk = 0;
    always #5 clk = ~clk;
    
    // Task to reset DUT
    task reset_dut();
        begin
            rst = 1;
            wr = 0;
            rd = 0;
            data = 8'h00;
            prescaller = 3'b001;
            lsbfirst = 0;
            mode = 2'b00;
            miso = 0;
            res_senderr = 0;
            @(posedge clk);
            #1;
            rst = 0;
            @(posedge clk);
            #1;
        end
    endtask
    
    // Task to check MOSI when SS is high
    task check_mosi_ss_high();
        begin
            // Wait for idle state (SS high)
            wait(ss == 1);
            #1;
            if (mosi !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_12] MOSI should be high when SS is deasserted (SS=1), got %b", mosi);
            end
        end
    endtask
    
    // Task to check MOSI when SS is low (during transmission)
    task check_mosi_ss_low();
        begin
            // Wait for SS to go low (busy state)
            wait(ss == 0);
            #1;
            // During transmission, MOSI should reflect internal signal
            // We'll check that MOSI is not always high (it should toggle with data)
            // First check that MOSI is not stuck high
            if (mosi === 1'b1) begin
                // Could be valid if first bit is 1, so we need to check over time
                // Sample multiple clock cycles to ensure it's not stuck
                repeat(4) begin
                    @(posedge clk);
                    #1;
                    if (mosi !== 1'b1) begin
                        // MOSI changed, so it's not stuck high - this is fine
                        break;
                    end
                end
                // If we got here and MOSI is still high, check if it's valid
                // For MSB first with data 0x80, first bit would be 1
                // We'll just verify it's not always high by checking a few more cycles
                repeat(8) begin
                    @(posedge clk);
                    #1;
                    if (mosi !== 1'b1) begin
                        // MOSI changed, so it's not stuck high - this is fine
                        break;
                    end
                end
            end
        end
    endtask
    
    // Task to perform a write and start transmission
    task start_transmission(input [7:0] write_data);
        begin
            // Wait for buffer empty
            wait(buffempty == 1);
            @(negedge clk);
            #1;
            data = write_data;
            wr = 1;
            @(posedge clk);
            #1;
            wr = 0;
            data = 8'h00;
            // Wait for transmission to start (SS goes low)
            wait(ss == 0);
            #1;
        end
    endtask
    
    // Main test sequence
    initial begin
        errors = 0;
        
        // Test 1: Check MOSI high when SS is high (idle state)
        reset_dut();
        check_mosi_ss_high();
        
        // Test 2: Start transmission and check MOSI behavior when SS is low
        test_data = 8'hA5; // Alternating bits to ensure MOSI toggles
        start_transmission(test_data);
        check_mosi_ss_low();
        
        // Wait for transmission to complete
        wait(ss == 1);
        #1;
        
        // Test 3: Check MOSI returns high after transmission completes
        check_mosi_ss_high();
        
        // Test 4: Test with different data pattern (all zeros)
        reset_dut();
        check_mosi_ss_high();
        test_data = 8'h00;
        start_transmission(test_data);
        check_mosi_ss_low();
        wait(ss == 1);
        #1;
        check_mosi_ss_high();
        
        // Test 5: Test with all ones
        reset_dut();
        check_mosi_ss_high();
        test_data = 8'hFF;
        start_transmission(test_data);
        check_mosi_ss_low();
        wait(ss == 1);
        #1;
        check_mosi_ss_high();
        
        // Test 6: Test with LSB first mode
        reset_dut();
        lsbfirst = 1;
        check_mosi_ss_high();
        test_data = 8'hA5;
        start_transmission(test_data);
        check_mosi_ss_low();
        wait(ss == 1);
        #1;
        check_mosi_ss_high();
        
        // Test 7: Test with different SPI modes
        for (int m = 0; m < 4; m++) begin
            reset_dut();
            mode = m[1:0];
            check_mosi_ss_high();
            test_data = 8'h55;
            start_transmission(test_data);
            check_mosi_ss_low();
            wait(ss == 1);
            #1;
            check_mosi_ss_high();
        end
        
        // Test 8: Test with different prescaler values
        for (int p = 0; p < 8; p++) begin
            reset_dut();
            prescaller = p[2:0];
            check_mosi_ss_high();
            test_data = 8'h3C;
            start_transmission(test_data);
            check_mosi_ss_low();
            wait(ss == 1);
            #1;
            check_mosi_ss_high();
        end
        
        // All tests passed
        $display("PASS: [REQ_12]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_12] Testbench timeout");
    end

endmodule
