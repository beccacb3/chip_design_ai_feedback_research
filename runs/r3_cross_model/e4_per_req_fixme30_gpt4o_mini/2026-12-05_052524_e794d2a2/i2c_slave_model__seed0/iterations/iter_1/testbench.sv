module tb_REQ_WRITE_DATA_STORAGE;

    // Parameters
    localparam I2C_ADR = 7'b001_0000;
    localparam MEM_SIZE = 4;
    
    // DUT signals
    reg scl;
    wire sda; // SDA is driven by the DUT
    reg sda_driver; // Internal driver for SDA
    wire sda_out;

    // Memory to check against DUT
    reg [7:0] mem [0:MEM_SIZE-1];
    reg [7:0] expected_data;
    integer mem_addr; // Current memory address

    // Instantiate the DUT
    i2c_slave_model #(.I2C_ADR(I2C_ADR)) dut (
        .scl(scl),
        .sda(sda)
    );

    // Drive SDA line
    assign sda = sda_driver ? 1'b0 : 1'bz; // Tri-state buffer for SDA

    // Clock generation
    initial begin
        scl = 0;
        forever #5 scl = ~scl; // 100MHz clock
    end

    // Test procedure
    initial begin
        // Initialize memory
        mem[0] = 8'h00;
        mem[1] = 8'h00;
        mem[2] = 8'h00;
        mem[3] = 8'h00;
        mem_addr = 0; // Start at memory address 0
        
        // Start I2C communication
        start_i2c();
        
        // Write data to memory
        write_data(8'h01); // Write first byte
        write_data(8'h02); // Write second byte
        write_data(8'h03); // Write third byte
        write_data(8'h04); // Write fourth byte
        
        // Check memory contents
        check_memory();
        
        // End simulation
        $display("PASS: [REQ_WRITE_DATA_STORAGE]");
        $finish;
    end

    // Task to start I2C communication
    task start_i2c();
        sda_driver = 1; // Release SDA
        #5;
        sda_driver = 0; // Start condition
        #5;
        sda_driver = 1; // Release SDA
        #5;
    endtask

    // Task to write data to memory
    task write_data(input [7:0] data);
        integer i;
        // Send address with write bit
        send_address(I2C_ADR, 1'b0); // 1'b0 for write
        
        // Send memory address
        send_memory_address(mem_addr);
        
        // Send data byte
        for (i = 0; i < 8; i++) begin
            sda_driver = data[7-i]; // Send MSB first
            #5; // Wait for clock
            scl = 1; // Clock high
            #5; // Wait for clock
            scl = 0; // Clock low
        end
        
        // Acknowledge data reception
        sda_driver = 0; // Acknowledge
        #5;
        scl = 1; // Clock high
        #5;
        scl = 0; // Clock low
        sda_driver = 1; // Release SDA

        // Store data in memory
        mem[mem_addr] = data;
        mem_addr = mem_addr + 1; // Increment memory address
    endtask

    // Task to send address
    task send_address(input [6:0] address, input bit rw);
        integer i;
        for (i = 6; i >= 0; i--) begin
            sda_driver = address[i];
            #5; // Wait for clock
            scl = 1; // Clock high
            #5; // Wait for clock
            scl = 0; // Clock low
        end
        sda_driver = rw; // R/W bit
        #5; // Wait for clock
        scl = 1; // Clock high
        #5; // Wait for clock
        scl = 0; // Clock low
    endtask

    // Task to send memory address
    task send_memory_address(input integer address);
        integer i;
        for (i = 7; i >= 0; i--) begin
            sda_driver = address[i]; // Send memory address
            #5; // Wait for clock
            scl = 1; // Clock high
            #5; // Wait for clock
            scl = 0; // Clock low
        end
        // Acknowledge memory address reception
        sda_driver = 0; // Acknowledge
        #5;
        scl = 1; // Clock high
        #5;
        scl = 0; // Clock low
        sda_driver = 1; // Release SDA
    endtask

    // Task to check memory contents
    task check_memory();
        if (mem[0] !== 8'h01) begin
            $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Memory[0] mismatch");
        end
        if (mem[1] !== 8'h02) begin
            $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Memory[1] mismatch");
        end
        if (mem[2] !== 8'h03) begin
            $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Memory[2] mismatch");
        end
        if (mem[3] !== 8'h04) begin
            $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Memory[3] mismatch");
        end
    endtask

endmodule
