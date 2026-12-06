`timescale 1ns/1ps

module tb_REQ_READ_DATA_PRELOAD;
    // DUT signals
    reg scl;
    wire sda;
    
    // Testbench control
    reg sda_drive;
    reg sda_enable;
    wire sda_bus = sda_enable ? sda_drive : 1'bz;
    
    // DUT instantiation
    i2c_slave_model #(.I2C_ADR(7'b001_0000)) dut (
        .scl(scl),
        .sda(sda_bus)
    );
    
    // Internal signals for monitoring
    reg [7:0] mem_expected [0:3];
    
    // Tasks
    task init_bus;
        begin
            scl = 1'b1;
            sda_drive = 1'b1;
            sda_enable = 1'b1;
            #10;
        end
    endtask
    
    task start_condition;
        begin
            // Ensure bus is idle
            sda_drive = 1'b1;
            sda_enable = 1'b1;
            scl = 1'b1;
            #5;
            // Start condition: SDA falls while SCL is high
            sda_drive = 1'b0;
            #5;  // Hold SCL high after SDA falls
            scl = 1'b0;
            #2;
        end
    endtask
    
    task stop_condition;
        begin
            // Ensure SDA is low
            sda_drive = 1'b0;
            sda_enable = 1'b1;
            #2;
            // Stop condition: SDA rises while SCL is high
            scl = 1'b1;
            #5;
            sda_drive = 1'b1;
            #5;
        end
    endtask
    
    task send_byte(input [7:0] data);
        integer i;
        begin
            for (i = 7; i >= 0; i = i - 1) begin
                sda_drive = data[i];
                sda_enable = 1'b1;
                #2;  // Setup time
                scl = 1'b1;
                #5;  // Clock high time
                scl = 1'b0;
                #2;  // Clock low time
            end
        end
    endtask
    
    task send_ack;
        begin
            sda_drive = 1'b0;
            sda_enable = 1'b1;
            #2;
            scl = 1'b1;
            #5;
            scl = 1'b0;
            #2;
        end
    endtask
    
    task send_nack;
        begin
            sda_drive = 1'b1;
            sda_enable = 1'b1;
            #2;
            scl = 1'b1;
            #5;
            scl = 1'b0;
            #2;
        end
    endtask
    
    task read_byte(output [7:0] data);
        integer i;
        reg [7:0] temp;
        begin
            temp = 8'h00;
            sda_enable = 1'b0; // Release SDA for slave to drive
            for (i = 7; i >= 0; i = i - 1) begin
                #2;
                scl = 1'b1;
                #5;
                temp[i] = sda_bus;
                scl = 1'b0;
                #2;
            end
            data = temp;
        end
    endtask
    
    task check_ack;
        begin
            sda_enable = 1'b0; // Release SDA
            #2;
            scl = 1'b1;
            #5;
            if (sda_bus !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Expected ACK from slave");
            end
            scl = 1'b0;
            #2;
        end
    endtask
    
    task write_mem(input [7:0] mem_addr, input [7:0] data);
        begin
            // Start condition
            start_condition;
            // Send address with write bit
            send_byte({7'b001_0000, 1'b0});
            check_ack;
            // Send memory address
            send_byte(mem_addr);
            check_ack;
            // Send data
            send_byte(data);
            check_ack;
            // Stop condition
            stop_condition;
            #10;
        end
    endtask
    
    task read_mem(input [7:0] mem_addr, output [7:0] data);
        reg [7:0] read_data;
        begin
            // Start condition
            start_condition;
            // Send address with write bit (to set memory address)
            send_byte({7'b001_0000, 1'b0});
            check_ack;
            // Send memory address
            send_byte(mem_addr);
            check_ack;
            // Repeated start
            start_condition;
            // Send address with read bit
            send_byte({7'b001_0000, 1'b1});
            check_ack;
            // Read data
            read_byte(read_data);
            send_nack;
            // Stop condition
            stop_condition;
            data = read_data;
            #10;
        end
    endtask
    
    // Test sequence
    initial begin
        integer i;
        reg [7:0] read_data;
        
        // Initialize
        init_bus;
        
        // Initialize memory with known values
        for (i = 0; i < 4; i = i + 1) begin
            mem_expected[i] = 8'hA0 + i;
        end
        
        // Write test data to memory
        write_mem(8'h00, mem_expected[0]);
        write_mem(8'h01, mem_expected[1]);
        write_mem(8'h02, mem_expected[2]);
        write_mem(8'h03, mem_expected[3]);
        
        // Test read preload for each memory location
        for (i = 0; i < 4; i = i + 1) begin
            read_mem(8'h00 + i, read_data);
            if (read_data !== mem_expected[i]) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Read data mismatch at address %0d: expected %h, got %h", i, mem_expected[i], read_data);
            end
        end
        
        // Test corner case: read from address 0x03 (last memory location)
        read_mem(8'h03, read_data);
        if (read_data !== mem_expected[3]) begin
            $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Read data mismatch at last address: expected %h, got %h", mem_expected[3], read_data);
        end
        
        // Test corner case: read from address 0x00 (first memory location)
        read_mem(8'h00, read_data);
        if (read_data !== mem_expected[0]) begin
            $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Read data mismatch at first address: expected %h, got %h", mem_expected[0], read_data);
        end
        
        // Test corner case: read after write to same address
        write_mem(8'h02, 8'h5A);
        mem_expected[2] = 8'h5A;
        read_mem(8'h02, read_data);
        if (read_data !== mem_expected[2]) begin
            $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Read data mismatch after write: expected %h, got %h", mem_expected[2], read_data);
        end
        
        // Test corner case: read multiple times from same address
        read_mem(8'h01, read_data);
        if (read_data !== mem_expected[1]) begin
            $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] First read mismatch at address 1: expected %h, got %h", mem_expected[1], read_data);
        end
        read_mem(8'h01, read_data);
        if (read_data !== mem_expected[1]) begin
            $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Second read mismatch at address 1: expected %h, got %h", mem_expected[1], read_data);
        end
        
        // Test corner case: read with different data values
        write_mem(8'h00, 8'h00);
        mem_expected[0] = 8'h00;
        read_mem(8'h00, read_data);
        if (read_data !== 8'h00) begin
            $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Read zero data mismatch: expected 00, got %h", read_data);
        end
        
        write_mem(8'h00, 8'hFF);
        mem_expected[0] = 8'hFF;
        read_mem(8'h00, read_data);
        if (read_data !== 8'hFF) begin
            $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Read max data mismatch: expected FF, got %h", read_data);
        end
        
        $display("PASS: [REQ_READ_DATA_PRELOAD]");
        $finish;
    end

endmodule
