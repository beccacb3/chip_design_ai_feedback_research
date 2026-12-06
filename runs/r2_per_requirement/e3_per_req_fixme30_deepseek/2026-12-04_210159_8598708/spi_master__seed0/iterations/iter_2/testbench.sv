`timescale 1ns/1ps

module tb_REQ_10;
    // DUT interface signals
    logic clk;
    logic rst;
    wire [7:0] data;
    logic wr;
    logic rd;
    wire buffempty;
    logic [2:0] prescaller;
    wire sck;
    wire mosi;
    logic miso;
    wire ss;
    logic lsbfirst;
    logic [1:0] mode;
    wire senderr;
    logic res_senderr;
    wire charreceived;
    
    // Testbench control signals
    logic [7:0] data_drive;
    logic data_enable;
    
    // Bidirectional data port handling
    assign data = data_enable ? data_drive : 8'hZ;
    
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
    
    // Task to initialize DUT
    task initialize_dut();
        begin
            rst = 1;
            wr = 0;
            rd = 0;
            prescaller = 3'b001;
            lsbfirst = 0;
            mode = 2'b00;
            miso = 0;
            res_senderr = 0;
            data_enable = 0;
            data_drive = 8'h00;
            @(posedge clk);
            #1;
            rst = 0;
            @(posedge clk);
            #1;
        end
    endtask
    
    // Task to write data to DUT
    task write_data(input [7:0] write_val);
        begin
            data_enable = 1;
            data_drive = write_val;
            wr = 1;
            @(posedge clk);
            #1;
            wr = 0;
            data_enable = 0;
        end
    endtask
    
    // Task to wait for transmission completion
    task wait_for_transmission();
        integer i;
        logic transmission_done;
        begin
            transmission_done = 0;
            for (i = 0; i < 200; i = i + 1) begin
                @(posedge clk);
                #1;
                if (charreceived) begin
                    transmission_done = 1;
                    i = 200; // exit loop
                end
            end
            if (!transmission_done) begin
                $fatal(1, "FAIL: [REQ_10] Transmission timeout");
            end
        end
    endtask
    
    // Test 1: Read inactive - data should be high-impedance
    task test_read_inactive();
        begin
            $display("Testing read inactive: data should be high-impedance");
            
            // Initialize DUT
            initialize_dut();
            
            // Set rd = 0
            rd = 0;
            @(posedge clk);
            #1;
            
            // Check data is high-impedance
            if (data !== 8'hZ) begin
                $fatal(1, "FAIL: [REQ_10] Data port not high-impedance when read is inactive");
            end
            
            // Also test after a transmission with rd still inactive
            write_data(8'hA5);
            wait_for_transmission();
            
            // Check data is still high-impedance after transmission
            if (data !== 8'hZ) begin
                $fatal(1, "FAIL: [REQ_10] Data port not high-impedance after transmission with read inactive");
            end
        end
    endtask
    
    // Test 2: Read active - data should drive output buffer
    task test_read_active();
        logic [7:0] expected_data;
        begin
            $display("Testing read active: data should drive output buffer");
            
            // Initialize DUT
            initialize_dut();
            
            // Write data and wait for transmission
            write_data(8'h3C);
            wait_for_transmission();
            
            // Assert read
            rd = 1;
            @(posedge clk);
            #1;
            
            // Expected data should be the received data (miso was 0, so output should be 0)
            expected_data = 8'h00;
            
            // Check data port drives the output buffer
            if (data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_10] Data port does not drive output buffer when read is active");
            end
            
            // Deassert read
            rd = 0;
            @(posedge clk);
            #1;
            
            // Check data returns to high-impedance
            if (data !== 8'hZ) begin
                $fatal(1, "FAIL: [REQ_10] Data port not high-impedance after read deasserted");
            end
        end
    endtask
    
    // Test 3: Read active with actual received data
    task test_read_active_with_data();
        logic [7:0] expected_data;
        begin
            $display("Testing read active with received data");
            
            // Initialize DUT
            initialize_dut();
            
            // Set miso to provide data during transmission
            miso = 1;
            
            // Write data and wait for transmission
            write_data(8'h55);
            wait_for_transmission();
            
            // Assert read
            rd = 1;
            @(posedge clk);
            #1;
            
            // Expected data should be all 1s since miso was high
            expected_data = 8'hFF;
            
            // Check data port drives the output buffer
            if (data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_10] Data port does not drive correct output buffer value when read is active");
            end
            
            // Deassert read
            rd = 0;
            @(posedge clk);
            #1;
            
            // Check data returns to high-impedance
            if (data !== 8'hZ) begin
                $fatal(1, "FAIL: [REQ_10] Data port not high-impedance after read deasserted");
            end
        end
    endtask
    
    // Test 4: Multiple read cycles
    task test_multiple_reads();
        logic [7:0] expected_data;
        begin
            $display("Testing multiple read cycles");
            
            // Initialize DUT
            initialize_dut();
            
            // First transmission with miso = 0
            miso = 0;
            write_data(8'hAA);
            wait_for_transmission();
            
            // Read first result
            rd = 1;
            @(posedge clk);
            #1;
            
            expected_data = 8'h00;
            if (data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_10] First read data mismatch");
            end
            
            rd = 0;
            @(posedge clk);
            #1;
            
            // Second transmission with miso = 1
            miso = 1;
            write_data(8'hBB);
            wait_for_transmission();
            
            // Read second result
            rd = 1;
            @(posedge clk);
            #1;
            
            expected_data = 8'hFF;
            if (data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_10] Second read data mismatch");
            end
            
            rd = 0;
            @(posedge clk);
            #1;
            
            // Check high-impedance after final read
            if (data !== 8'hZ) begin
                $fatal(1, "FAIL: [REQ_10] Data port not high-impedance after final read deasserted");
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Run all tests
        test_read_inactive();
        test_read_active();
        test_read_active_with_data();
        test_multiple_reads();
        
        // All tests passed
        $display("PASS: [REQ_10]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_10] Testbench timeout");
    end
    
endmodule
